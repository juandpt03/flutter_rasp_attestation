import 'package:flutter/foundation.dart';

import '../enums/attestation_platform.dart';
import '../enums/attestation_status.dart';

/// Result of [FlutterRaspAttestation.attest].
@immutable
class AttestationResult {
  /// Creates a result.
  const AttestationResult({
    required this.status,
    required this.platform,
    this.token,
    this.keyId,
    this.isFirstAttestation = false,
    this.errorCode,
  });

  /// Whether a token was produced.
  final AttestationStatus status;

  /// Provider that handled the request.
  final AttestationPlatform platform;

  /// Evidence to send to the backend, present only when [status] is
  /// [AttestationStatus.ok].
  ///
  /// Android: the Play Integrity token, decoded by the backend through
  /// Google's `decodeIntegrityToken`. iOS: base64 of the CBOR attestation
  /// object when [isFirstAttestation] is true, otherwise base64 of the
  /// CBOR assertion.
  final String? token;

  /// iOS only: App Attest key identifier (base64) the backend uses to
  /// find the stored public key.
  final String? keyId;

  /// iOS only: true when [token] is an attestation object for a new key,
  /// false when it is an assertion signed by an already attested key.
  final bool isFirstAttestation;

  /// Raw platform error name for logs and backend policy, such as
  /// `PLAY_SERVICES_NOT_FOUND` or `serverUnavailable`.
  final String? errorCode;

  /// Shortcut for `status == AttestationStatus.ok`.
  bool get isOk => status == AttestationStatus.ok;

  @override
  bool operator ==(Object other) =>
      other is AttestationResult &&
      other.status == status &&
      other.platform == platform &&
      other.token == token &&
      other.keyId == keyId &&
      other.isFirstAttestation == isFirstAttestation &&
      other.errorCode == errorCode;

  @override
  int get hashCode => Object.hash(
    status,
    platform,
    token,
    keyId,
    isFirstAttestation,
    errorCode,
  );

  @override
  String toString() =>
      'AttestationResult(status: ${status.name}, platform: ${platform.name}, '
      'token: ${token == null ? null : '${token!.length} chars'}, '
      'keyId: $keyId, isFirstAttestation: $isFirstAttestation, '
      'errorCode: $errorCode)';
}
