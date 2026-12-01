/// @docImport 'package:flutter_rasp_attestation/src/app/app.dart';
/// @docImport 'package:flutter_rasp_attestation/src/domain/entities/entities.dart';
library;

/// Outcome of [FlutterRaspAttestation.attest].
///
/// Only [ok] carries a token. The other values describe why no token
/// was produced so the backend can apply its own policy.
enum AttestationStatus {
  /// A token was produced and must be verified by the backend.
  ok,

  /// The device or platform cannot attest: App Attest unsupported
  /// (simulator, older hardware), a platform other than Android or iOS,
  /// or a missing Android Cloud project number.
  unsupported,

  /// Attestation exists on this platform but is not reachable right now:
  /// Google Play Store or Play services missing or outdated, or Apple's
  /// App Attest server unavailable. Retrying later may succeed.
  unavailable,

  /// The platform throttled the request. Retry with backoff.
  rateLimited,

  /// Any other error. See [AttestationResult.errorCode].
  failed,
}
