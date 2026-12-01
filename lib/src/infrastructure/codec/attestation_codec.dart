import 'package:flutter/foundation.dart';
import 'package:flutter_rasp_attestation/src/domain/domain.dart';
import 'package:flutter_rasp_attestation/src/infrastructure/generated/generated.dart';

AttestationStatus decodeStatus(String name) {
  for (final status in AttestationStatus.values) {
    if (status.name == name) return status;
  }
  return AttestationStatus.failed;
}

AttestationPlatform decodePlatform(String name) {
  for (final platform in AttestationPlatform.values) {
    if (platform.name == name) return platform;
  }
  return currentAttestationPlatform();
}

AttestationPlatform currentAttestationPlatform() {
  if (kIsWeb) return AttestationPlatform.none;
  return switch (defaultTargetPlatform) {
    TargetPlatform.android => AttestationPlatform.playIntegrity,
    TargetPlatform.iOS => AttestationPlatform.appAttest,
    _ => AttestationPlatform.none,
  };
}

AttestationResult resultFromMessage(AttestResultMessage message) {
  final status = decodeStatus(message.status);
  final ok = status == AttestationStatus.ok;
  return AttestationResult(
    status: status,
    platform: decodePlatform(message.platform),
    token: ok ? message.token : null,
    keyId: message.keyId,
    isFirstAttestation: ok && message.isFirstAttestation,
    errorCode: message.errorCode,
  );
}
