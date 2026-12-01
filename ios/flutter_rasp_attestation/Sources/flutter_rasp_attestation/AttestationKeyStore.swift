import Foundation
import Security

/// App Attest key identifier persisted in the Keychain. Keys cannot be
/// recovered once their identifier is lost, and they do not survive a
/// reinstall, device migration or backup restore.
struct StoredAttestationKey: Codable, Equatable {
    let keyId: String
    let attested: Bool
}

final class AttestationKeyStore {
    private let service = "com.juandpt.flutter_rasp_attestation"
    private let account = "appAttestKey"

    func load() -> StoredAttestationKey? {
        var query = baseQuery()
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data else { return nil }
        return try? JSONDecoder().decode(StoredAttestationKey.self, from: data)
    }

    func save(_ key: StoredAttestationKey) {
        guard let data = try? JSONEncoder().encode(key) else { return }
        let attributes: [String: Any] = [
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly,
        ]
        let status = SecItemUpdate(baseQuery() as CFDictionary, attributes as CFDictionary)
        if status == errSecItemNotFound {
            var query = baseQuery()
            query.merge(attributes) { _, new in new }
            SecItemAdd(query as CFDictionary, nil)
        }
    }

    func delete() {
        SecItemDelete(baseQuery() as CFDictionary)
    }

    private func baseQuery() -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
    }
}
