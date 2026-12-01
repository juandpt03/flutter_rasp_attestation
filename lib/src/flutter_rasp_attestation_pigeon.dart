import 'package:flutter/foundation.dart';

import 'codec/attestation_codec.dart';
import 'flutter_rasp_attestation_platform_interface.dart';
import 'generated/attestation_api.g.dart';
import 'models/attestation_result.dart';

/// Pigeon-based implementation of [FlutterRaspAttestationPlatform].
class PigeonFlutterRaspAttestation extends FlutterRaspAttestationPlatform {
  PigeonFlutterRaspAttestation({FlutterRaspAttestationHostApi? hostApi})
    : _hostApi = hostApi ?? FlutterRaspAttestationHostApi();

  final FlutterRaspAttestationHostApi _hostApi;

  @override
  Future<AttestationResult> attest({
    required Uint8List challenge,
    Uint8List? requestData,
    int? androidCloudProjectNumber,
  }) async {
    final message = await _hostApi.attest(
      AttestRequestMessage(
        challenge: challenge,
        requestData: requestData,
        androidCloudProjectNumber: androidCloudProjectNumber,
      ),
    );
    return resultFromMessage(message);
  }

  @override
  Future<void> prepare({int? androidCloudProjectNumber}) =>
      _hostApi.prepare(androidCloudProjectNumber);

  @override
  Future<void> resetKey() => _hostApi.resetKey();
}
