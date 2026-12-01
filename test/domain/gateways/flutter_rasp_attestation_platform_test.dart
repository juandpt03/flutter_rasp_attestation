import 'package:flutter_rasp_attestation/src/domain/domain.dart';
import 'package:flutter_rasp_attestation/src/infrastructure/infrastructure.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes/fake_attestation_platform.dart';
import '../../support/fakes/unverified_attestation_platform.dart';

void main() {
  test('accepts an implementation that extends the interface', () {
    expect(
      () =>
          FlutterRaspAttestationPlatform.verify(PigeonFlutterRaspAttestation()),
      returnsNormally,
    );
  });

  test('accepts a test double carrying the mock mixin', () {
    expect(
      () => FlutterRaspAttestationPlatform.verify(FakeAttestationPlatform()),
      returnsNormally,
    );
  });

  test('rejects an implementation that only implements the interface', () {
    expect(
      () => FlutterRaspAttestationPlatform.verify(
        UnverifiedAttestationPlatform(),
      ),
      throwsA(isA<AssertionError>()),
    );
  });
}
