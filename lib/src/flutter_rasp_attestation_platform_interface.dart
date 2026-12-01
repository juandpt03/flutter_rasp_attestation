import 'package:flutter/foundation.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import 'flutter_rasp_attestation_pigeon.dart';
import 'models/attestation_result.dart';

/// Platform interface for flutter_rasp_attestation.
abstract class FlutterRaspAttestationPlatform extends PlatformInterface {
  FlutterRaspAttestationPlatform() : super(token: _token);

  static final Object _token = Object();

  static FlutterRaspAttestationPlatform _instance =
      PigeonFlutterRaspAttestation();

  static FlutterRaspAttestationPlatform get instance => _instance;

  static set instance(FlutterRaspAttestationPlatform instance) {
    PlatformInterface.verifyToken(instance, _token);
    _instance = instance;
  }

  Future<AttestationResult> attest({
    required Uint8List challenge,
    Uint8List? requestData,
    int? androidCloudProjectNumber,
  });

  Future<void> prepare({int? androidCloudProjectNumber});

  Future<void> resetKey();
}
