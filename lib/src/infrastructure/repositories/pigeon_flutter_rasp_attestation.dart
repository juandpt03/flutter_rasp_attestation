import 'dart:typed_data';

import 'package:flutter_rasp_attestation/src/domain/domain.dart';
import 'package:flutter_rasp_attestation/src/infrastructure/codec/codec.dart';
import 'package:flutter_rasp_attestation/src/infrastructure/generated/generated.dart';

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
