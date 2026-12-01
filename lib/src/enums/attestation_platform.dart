/// Attestation provider that produced an [AttestationResult].
enum AttestationPlatform {
  /// Google Play Integrity API, standard requests (Android).
  playIntegrity,

  /// Apple App Attest from the DeviceCheck framework (iOS).
  appAttest,

  /// No attestation provider on this platform.
  none,
}
