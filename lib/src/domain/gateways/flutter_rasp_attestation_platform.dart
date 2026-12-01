import 'dart:typed_data';

import 'package:flutter_rasp_attestation/src/domain/entities/entities.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

abstract class FlutterRaspAttestationPlatform extends PlatformInterface {
  FlutterRaspAttestationPlatform() : super(token: _token);

  static final Object _token = Object();

  static void verify(FlutterRaspAttestationPlatform platform) =>
      PlatformInterface.verifyToken(platform, _token);

  Future<AttestationResult> attest({
    required Uint8List challenge,
    Uint8List? requestData,
    int? androidCloudProjectNumber,
  });

  Future<void> prepare({int? androidCloudProjectNumber});

  Future<void> resetKey();
}
