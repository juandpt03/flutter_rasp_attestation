import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_rasp_attestation/flutter_rasp_attestation.dart';
// ignore: implementation_imports
import 'package:flutter_rasp_attestation/src/flutter_rasp_attestation_pigeon.dart';
// ignore: implementation_imports
import 'package:flutter_rasp_attestation/src/flutter_rasp_attestation_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/challenge.dart';
import 'support/fakes/fake_attestation_platform.dart';
import 'support/fresh_attestation.dart';
import 'support/platform_override.dart';

void main() {
  test('uses the Pigeon implementation by default', () {
    expect(
      FlutterRaspAttestationPlatform.instance,
      isA<PigeonFlutterRaspAttestation>(),
    );
  });

  group('configure', () {
    test('starts with an empty configuration', () {
      final attestation = freshAttestation();

      expect(attestation.config, const AttestationConfig());
    });

    test('replaces the configuration', () {
      final attestation = freshAttestation();

      attestation.configure(
        const AttestationConfig(androidCloudProjectNumber: 1),
      );
      attestation.configure(
        const AttestationConfig(androidCloudProjectNumber: 2),
      );

      expect(attestation.config.androidCloudProjectNumber, 2);
    });
  });

  group('attest', () {
    test('rejects a challenge shorter than 16 bytes', () async {
      final platform = usePlatform(FakeAttestationPlatform());
      final attestation = freshAttestation();

      await expectLater(
        attestation.attest(challenge: bytesOfLength(15)),
        throwsA(
          isA<ArgumentError>().having((e) => e.name, 'name', 'challenge'),
        ),
      );
      await expectLater(
        attestation.attest(challenge: Uint8List(0)),
        throwsArgumentError,
      );
      expect(platform.attestCalls, isEmpty);
    });

    test('accepts a 16-byte challenge', () async {
      final platform = usePlatform(FakeAttestationPlatform());
      final attestation = freshAttestation();

      final result = await attestation.attest(challenge: bytesOfLength(16));

      expect(result.isOk, isTrue);
      expect(platform.attestCalls, hasLength(1));
    });

    test('passes challenge, request data and configured project', () async {
      final platform = usePlatform(FakeAttestationPlatform());
      final attestation = freshAttestation()
        ..configure(const AttestationConfig(androidCloudProjectNumber: 42));
      final challenge = bytesOfLength(32);
      final requestData = Uint8List.fromList([9, 8, 7]);

      await attestation.attest(challenge: challenge, requestData: requestData);

      final call = platform.attestCalls.single;
      expect(call.challenge, challenge);
      expect(call.requestData, requestData);
      expect(call.androidCloudProjectNumber, 42);
    });

    test('returns the platform result unchanged', () async {
      const expected = AttestationResult(
        status: AttestationStatus.unavailable,
        platform: AttestationPlatform.playIntegrity,
        errorCode: 'PLAY_STORE_NOT_FOUND',
      );
      usePlatform(FakeAttestationPlatform(result: expected));
      final attestation = freshAttestation();

      final result = await attestation.attest(challenge: bytesOfLength(16));

      expect(result, expected);
    });

    test('reports unsupported when no plugin is registered', () async {
      usePlatform(FakeAttestationPlatform()).error = MissingPluginException(
        'none',
      );
      final attestation = freshAttestation();

      final result = await attestation.attest(challenge: bytesOfLength(16));

      expect(result.status, AttestationStatus.unsupported);
      expect(result.platform, AttestationPlatform.none);
      expect(result.token, isNull);
    });

    test('reports failed with the code of a platform exception', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      usePlatform(FakeAttestationPlatform()).error = PlatformException(
        code: 'channel-error',
      );
      final attestation = freshAttestation();

      final result = await attestation.attest(challenge: bytesOfLength(16));

      expect(result.status, AttestationStatus.failed);
      expect(result.platform, AttestationPlatform.appAttest);
      expect(result.errorCode, 'channel-error');
    });

    test('does not swallow unexpected errors', () async {
      usePlatform(FakeAttestationPlatform()).error = StateError('bug');
      final attestation = freshAttestation();

      await expectLater(
        attestation.attest(challenge: bytesOfLength(16)),
        throwsStateError,
      );
    });
  });

  group('prepare', () {
    test('sends the configured project number', () async {
      final platform = usePlatform(FakeAttestationPlatform());
      final attestation = freshAttestation()
        ..configure(const AttestationConfig(androidCloudProjectNumber: 7));

      await attestation.prepare();

      expect(platform.prepareCalls, [7]);
    });

    test('is a no-op without a registered plugin', () async {
      usePlatform(FakeAttestationPlatform()).error = MissingPluginException(
        'none',
      );
      final attestation = freshAttestation();

      await expectLater(attestation.prepare(), completes);
    });
  });

  group('resetKey', () {
    test('forwards to the platform', () async {
      final platform = usePlatform(FakeAttestationPlatform());
      final attestation = freshAttestation();

      await attestation.resetKey();

      expect(platform.resetKeyCalls, 1);
    });

    test('is a no-op without a registered plugin', () async {
      usePlatform(FakeAttestationPlatform()).error = MissingPluginException(
        'none',
      );
      final attestation = freshAttestation();

      await expectLater(attestation.resetKey(), completes);
    });
  });
}
