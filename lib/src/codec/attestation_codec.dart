import 'package:flutter/foundation.dart';

import '../enums/attestation_platform.dart';
import '../enums/attestation_status.dart';
import '../generated/attestation_api.g.dart';
import '../models/attestation_result.dart';

/// Decodes a native status name; unknown names become
/// [AttestationStatus.failed] so a newer native side never crashes Dart.
AttestationStatus decodeStatus(String name) {
  for (final status in AttestationStatus.values) {
    if (status.name == name) return status;
  }
  return AttestationStatus.failed;
}

/// Decodes a native platform name, falling back to the running platform.
AttestationPlatform decodePlatform(String name) {
  for (final platform in AttestationPlatform.values) {
    if (platform.name == name) return platform;
  }
  return currentAttestationPlatform();
}

/// Provider expected on the platform the app runs on.
AttestationPlatform currentAttestationPlatform() {
  if (kIsWeb) return AttestationPlatform.none;
  return switch (defaultTargetPlatform) {
    TargetPlatform.android => AttestationPlatform.playIntegrity,
    TargetPlatform.iOS => AttestationPlatform.appAttest,
    _ => AttestationPlatform.none,
  };
}

/// Maps the Pigeon message to the public result. A token is only kept
/// for [AttestationStatus.ok], so callers can trust `token != null`.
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
