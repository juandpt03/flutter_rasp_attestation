import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/src/generated/attestation_api.g.dart',
    kotlinOut:
        'android/src/main/kotlin/com/juandpt/flutter_rasp_attestation/AttestationApi.g.kt',
    kotlinOptions: KotlinOptions(package: 'com.juandpt.flutter_rasp_attestation'),
    swiftOut:
        'ios/flutter_rasp_attestation/Sources/flutter_rasp_attestation/AttestationApi.g.swift',
    copyrightHeader: 'pigeons/copyright_header.txt',
  ),
)
class AttestRequestMessage {
  AttestRequestMessage({
    required this.challenge,
    this.requestData,
    this.androidCloudProjectNumber,
  });

  final Uint8List challenge;
  final Uint8List? requestData;
  final int? androidCloudProjectNumber;
}

/// `status` is one of `ok | unsupported | unavailable | rateLimited | failed`
/// and `platform` one of `playIntegrity | appAttest`; Dart decodes both.
class AttestResultMessage {
  AttestResultMessage({
    required this.status,
    required this.platform,
    this.token,
    this.keyId,
    required this.isFirstAttestation,
    this.errorCode,
  });

  final String status;
  final String platform;
  final String? token;
  final String? keyId;
  final bool isFirstAttestation;
  final String? errorCode;
}

@HostApi()
abstract class FlutterRaspAttestationHostApi {
  @asyncCallback
  AttestResultMessage attest(AttestRequestMessage request);

  @asyncCallback
  void prepare(int? androidCloudProjectNumber);

  @asyncCallback
  void resetKey();
}
