import 'package:flutter/foundation.dart';
import 'package:flutter_rasp_attestation/flutter_rasp_attestation.dart';
import 'package:flutter_rasp_attestation/src/codec/attestation_codec.dart';
import 'package:flutter_rasp_attestation/src/generated/attestation_api.g.dart';
import 'package:flutter_test/flutter_test.dart';

AttestResultMessage message({
  String status = 'ok',
  String platform = 'appAttest',
  String? token = 'token',
  String? keyId,
  bool isFirstAttestation = false,
  String? errorCode,
}) => AttestResultMessage(
  status: status,
  platform: platform,
  token: token,
  keyId: keyId,
  isFirstAttestation: isFirstAttestation,
  errorCode: errorCode,
);

void main() {
  group('decodeStatus', () {
    test('decodes every known status', () {
      for (final status in AttestationStatus.values) {
        expect(decodeStatus(status.name), status);
      }
    });

    test('treats an unknown status as failed', () {
      expect(decodeStatus('somethingNew'), AttestationStatus.failed);
      expect(decodeStatus(''), AttestationStatus.failed);
    });
  });

  group('decodePlatform', () {
    test('decodes every known platform', () {
      for (final platform in AttestationPlatform.values) {
        expect(decodePlatform(platform.name), platform);
      }
    });

    test('falls back to the running platform for unknown names', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);

      expect(decodePlatform('other'), AttestationPlatform.playIntegrity);
    });
  });

  group('currentAttestationPlatform', () {
    void expectFor(TargetPlatform target, AttestationPlatform expected) {
      debugDefaultTargetPlatformOverride = target;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      expect(currentAttestationPlatform(), expected);
    }

    test('is Play Integrity on Android', () {
      expectFor(TargetPlatform.android, AttestationPlatform.playIntegrity);
    });

    test('is App Attest on iOS', () {
      expectFor(TargetPlatform.iOS, AttestationPlatform.appAttest);
    });

    test('is none elsewhere', () {
      expectFor(TargetPlatform.macOS, AttestationPlatform.none);
    });
  });

  group('resultFromMessage', () {
    test('maps an iOS first attestation', () {
      final result = resultFromMessage(
        message(token: 'att', keyId: 'key', isFirstAttestation: true),
      );

      expect(
        result,
        const AttestationResult(
          status: AttestationStatus.ok,
          platform: AttestationPlatform.appAttest,
          token: 'att',
          keyId: 'key',
          isFirstAttestation: true,
        ),
      );
    });

    test('maps an Android token', () {
      final result = resultFromMessage(
        message(platform: 'playIntegrity', token: 'jwe'),
      );

      expect(result.status, AttestationStatus.ok);
      expect(result.platform, AttestationPlatform.playIntegrity);
      expect(result.token, 'jwe');
      expect(result.isFirstAttestation, isFalse);
    });

    test('maps an error with its code', () {
      final result = resultFromMessage(
        message(
          status: 'unavailable',
          platform: 'playIntegrity',
          token: null,
          errorCode: 'PLAY_SERVICES_NOT_FOUND',
        ),
      );

      expect(result.status, AttestationStatus.unavailable);
      expect(result.errorCode, 'PLAY_SERVICES_NOT_FOUND');
      expect(result.token, isNull);
    });

    test('drops a token and the first-attestation flag when not ok', () {
      final result = resultFromMessage(
        message(status: 'failed', token: 'stray', isFirstAttestation: true),
      );

      expect(result.token, isNull);
      expect(result.isFirstAttestation, isFalse);
    });

    test('keeps the keyId on failures for diagnostics', () {
      final result = resultFromMessage(
        message(status: 'rateLimited', token: null, keyId: 'key'),
      );

      expect(result.status, AttestationStatus.rateLimited);
      expect(result.keyId, 'key');
    });
  });
}
