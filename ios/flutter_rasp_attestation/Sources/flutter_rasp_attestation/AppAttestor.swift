import CryptoKit
import DeviceCheck
import Foundation

/// App Attest state machine: the first call attests a new key, later
/// calls sign assertions with it.
final class AppAttestor {
    private static let platform = "appAttest"

    private let service = DCAppAttestService.shared
    private let store = AttestationKeyStore()
    // One flow at a time, so two first calls never create two keys.
    private let queue = DispatchQueue(label: "com.juandpt.flutter_rasp_attestation", qos: .userInitiated)

    func attest(
        challenge: Data,
        requestData: Data?,
        completion: @escaping (AttestResultMessage) -> Void
    ) {
        queue.async { [self] in
            let done = DispatchSemaphore(value: 0)
            run(clientDataHash: Self.clientDataHash(challenge, requestData), retryOnInvalidKey: true) { result in
                completion(result)
                done.signal()
            }
            done.wait()
        }
    }

    func resetKey(completion: @escaping () -> Void) {
        queue.async { [self] in
            store.delete()
            completion()
        }
    }

    /// Binding shared with Android and the backend: SHA-256(challenge || requestData).
    static func clientDataHash(_ challenge: Data, _ requestData: Data?) -> Data {
        var sha256 = SHA256()
        sha256.update(data: challenge)
        if let requestData { sha256.update(data: requestData) }
        return Data(sha256.finalize())
    }

    private func run(
        clientDataHash: Data,
        retryOnInvalidKey: Bool,
        completion: @escaping (AttestResultMessage) -> Void
    ) {
        guard service.isSupported else {
            completion(Self.result(status: "unsupported"))
            return
        }
        switch store.load() {
        case let key? where key.attested:
            generateAssertion(key: key, clientDataHash: clientDataHash, retryOnInvalidKey: retryOnInvalidKey, completion: completion)
        case let key?:
            attestKey(key.keyId, clientDataHash: clientDataHash, retryOnInvalidKey: retryOnInvalidKey, completion: completion)
        case nil:
            service.generateKey { [self] keyId, error in
                guard let keyId else {
                    completion(Self.failure(error))
                    return
                }
                store.save(StoredAttestationKey(keyId: keyId, attested: false))
                attestKey(keyId, clientDataHash: clientDataHash, retryOnInvalidKey: retryOnInvalidKey, completion: completion)
            }
        }
    }

    private func attestKey(
        _ keyId: String,
        clientDataHash: Data,
        retryOnInvalidKey: Bool,
        completion: @escaping (AttestResultMessage) -> Void
    ) {
        service.attestKey(keyId, clientDataHash: clientDataHash) { [self] attestation, error in
            if let attestation {
                store.save(StoredAttestationKey(keyId: keyId, attested: true))
                completion(Self.result(
                    status: "ok",
                    token: attestation.base64EncodedString(),
                    keyId: keyId,
                    isFirstAttestation: true
                ))
                return
            }
            let code = Self.code(of: error)
            // Apple: retry later with the same key on serverUnavailable,
            // discard the key on any other attestation error.
            if code != .serverUnavailable { store.delete() }
            if code == .invalidKey && retryOnInvalidKey {
                run(clientDataHash: clientDataHash, retryOnInvalidKey: false, completion: completion)
                return
            }
            completion(Self.failure(error, keyId: keyId))
        }
    }

    private func generateAssertion(
        key: StoredAttestationKey,
        clientDataHash: Data,
        retryOnInvalidKey: Bool,
        completion: @escaping (AttestResultMessage) -> Void
    ) {
        service.generateAssertion(key.keyId, clientDataHash: clientDataHash) { [self] assertion, error in
            if let assertion {
                completion(Self.result(status: "ok", token: assertion.base64EncodedString(), keyId: key.keyId))
                return
            }
            if Self.code(of: error) == .invalidKey {
                store.delete()
                if retryOnInvalidKey {
                    run(clientDataHash: clientDataHash, retryOnInvalidKey: false, completion: completion)
                    return
                }
            }
            completion(Self.failure(error, keyId: key.keyId))
        }
    }

    private static func code(of error: Error?) -> DCError.Code? {
        (error as? DCError)?.code
    }

    private static func failure(_ error: Error?, keyId: String? = nil) -> AttestResultMessage {
        let status: String
        let name: String
        switch code(of: error) {
        case .featureUnsupported:
            (status, name) = ("unsupported", "featureUnsupported")
        case .serverUnavailable:
            (status, name) = ("unavailable", "serverUnavailable")
        case .invalidInput:
            (status, name) = ("failed", "invalidInput")
        case .invalidKey:
            (status, name) = ("failed", "invalidKey")
        case .unknownSystemFailure:
            (status, name) = ("failed", "unknownSystemFailure")
        case .some(let other):
            (status, name) = ("failed", "dcError\(other.rawValue)")
        case nil:
            (status, name) = ("failed", error.map { "\(($0 as NSError).domain)#\(($0 as NSError).code)" } ?? "unknown")
        }
        return result(status: status, keyId: keyId, errorCode: name)
    }

    private static func result(
        status: String,
        token: String? = nil,
        keyId: String? = nil,
        isFirstAttestation: Bool = false,
        errorCode: String? = nil
    ) -> AttestResultMessage {
        AttestResultMessage(
            status: status,
            platform: platform,
            token: token,
            keyId: keyId,
            isFirstAttestation: isFirstAttestation,
            errorCode: errorCode
        )
    }
}
