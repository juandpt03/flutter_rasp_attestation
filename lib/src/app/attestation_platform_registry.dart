import 'package:flutter_rasp_attestation/src/domain/domain.dart';
import 'package:flutter_rasp_attestation/src/infrastructure/infrastructure.dart';

abstract final class AttestationPlatformRegistry {
  static FlutterRaspAttestationPlatform _instance =
      PigeonFlutterRaspAttestation();

  static FlutterRaspAttestationPlatform get instance => _instance;

  static set instance(FlutterRaspAttestationPlatform platform) {
    FlutterRaspAttestationPlatform.verify(platform);
    _instance = platform;
  }
}
