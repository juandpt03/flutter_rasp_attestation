import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_rasp_attestation/src/app/attestation_platform_registry.dart';
import 'package:flutter_rasp_attestation/src/domain/domain.dart';
import 'package:flutter_rasp_attestation/src/infrastructure/infrastructure.dart';

/// Entry point of flutter_rasp_attestation.
///
/// ```dart
/// FlutterRaspAttestation.instance.configure(
///   const AttestationConfig(androidCloudProjectNumber: 123456789012),
/// );
/// final result = await FlutterRaspAttestation.instance.attest(
///   challenge: challengeFromServer,
///   requestData: requestBody,
/// );
/// ```
class FlutterRaspAttestation {
  FlutterRaspAttestation._();

  /// Shared instance.
  static final FlutterRaspAttestation instance = FlutterRaspAttestation._();

  /// Minimum challenge length in bytes accepted by [attest].
  static const int minChallengeLength = 16;

  FlutterRaspAttestationPlatform get _platform =>
      AttestationPlatformRegistry.instance;

  AttestationConfig _config = const AttestationConfig();

  /// Configuration used by [attest] and [prepare].
  AttestationConfig get config => _config;

  /// Sets the configuration. Call it once before [attest]; calling it
  /// again replaces the previous configuration.
  // ignore: use_setters_to_change_properties
  void configure(AttestationConfig config) {
    _config = config;
  }

  /// Produces attestation evidence bound to [challenge] and [requestData].
  ///
  /// The native side computes `SHA-256(challenge || requestData)` and binds
  /// it to the token: as `requestHash` on Android (base64url, no padding)
  /// and as `clientDataHash` on iOS. The backend recomputes the same hash
  /// from the request it receives.
  ///
  /// [challenge] must be a fresh, single-use value issued by your server,
  /// at least [minChallengeLength] bytes long; a shorter one throws an
  /// [ArgumentError]. Availability problems never throw: they are reported
  /// through [AttestationResult.status].
  Future<AttestationResult> attest({
    required Uint8List challenge,
    Uint8List? requestData,
  }) async {
    if (challenge.length < minChallengeLength) {
      throw ArgumentError.value(
        challenge.length,
        'challenge',
        'must be at least $minChallengeLength bytes',
      );
    }
    try {
      return await _platform.attest(
        challenge: challenge,
        requestData: requestData,
        androidCloudProjectNumber: _config.androidCloudProjectNumber,
      );
    } on MissingPluginException {
      return const AttestationResult(
        status: AttestationStatus.unsupported,
        platform: AttestationPlatform.none,
      );
    } on PlatformException catch (error) {
      return AttestationResult(
        status: AttestationStatus.failed,
        platform: currentAttestationPlatform(),
        errorCode: error.code,
      );
    }
  }

  /// Warms up the Android token provider so the first [attest] call is
  /// fast. Optional: [attest] prepares it lazily. No-op on iOS.
  ///
  /// Each warm-up counts against the Play Integrity daily quota of your
  /// Cloud project, so call it only when attestation will be used soon.
  Future<void> prepare() async {
    try {
      await _platform.prepare(
        androidCloudProjectNumber: _config.androidCloudProjectNumber,
      );
    } on MissingPluginException {
      return;
    }
  }

  /// iOS: deletes the stored App Attest key so the next [attest] call
  /// generates and attests a new one. Call it when the backend no longer
  /// knows the key (for example after a reinstall or a failed
  /// verification). No-op on Android.
  Future<void> resetKey() async {
    try {
      await _platform.resetKey();
    } on MissingPluginException {
      return;
    }
  }

  /// Restores the default configuration. Tests only.
  @visibleForTesting
  void resetForTesting() {
    _config = const AttestationConfig();
  }
}
