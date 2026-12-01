import Flutter
import UIKit

public class FlutterRaspAttestationPlugin: NSObject, FlutterPlugin, FlutterRaspAttestationHostApi {

    private let attestor = AppAttestor()

    public static func register(with registrar: FlutterPluginRegistrar) {
        FlutterRaspAttestationHostApiSetup.setUp(
            binaryMessenger: registrar.messenger(),
            api: FlutterRaspAttestationPlugin()
        )
    }

    func attest(
        request: AttestRequestMessage,
        completion: @escaping (Result<AttestResultMessage, Error>) -> Void
    ) {
        attestor.attest(
            challenge: request.challenge.data,
            requestData: request.requestData?.data
        ) { result in
            DispatchQueue.main.async { completion(.success(result)) }
        }
    }

    func prepare(androidCloudProjectNumber: Int64?, completion: @escaping (Result<Void, Error>) -> Void) {
        completion(.success(()))
    }

    func resetKey(completion: @escaping (Result<Void, Error>) -> Void) {
        attestor.resetKey {
            DispatchQueue.main.async { completion(.success(())) }
        }
    }
}
