import 'dart:typed_data';

import 'package:flutter_rasp_attestation/src/domain/domain.dart';

class UnverifiedAttestationPlatform implements FlutterRaspAttestationPlatform {
  @override
  Future<AttestationResult> attest({
    required Uint8List challenge,
    Uint8List? requestData,
    int? androidCloudProjectNumber,
  }) async => const AttestationResult(
    status: AttestationStatus.unsupported,
    platform: AttestationPlatform.none,
  );

  @override
  Future<void> prepare({int? androidCloudProjectNumber}) async {}

  @override
  Future<void> resetKey() async {}
}
