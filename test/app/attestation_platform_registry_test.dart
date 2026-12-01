import 'package:flutter_rasp_attestation/src/app/app.dart';
import 'package:flutter_rasp_attestation/src/infrastructure/infrastructure.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fakes/fake_attestation_platform.dart';
import '../support/fakes/unverified_attestation_platform.dart';
import '../support/platform_override.dart';

void main() {
  test('uses the Pigeon implementation by default', () {
    expect(
      AttestationPlatformRegistry.instance,
      isA<PigeonFlutterRaspAttestation>(),
    );
  });

  test('replaces the platform', () {
    final platform = usePlatform(FakeAttestationPlatform());

    expect(AttestationPlatformRegistry.instance, same(platform));
  });

  test('rejects a platform that does not extend the interface', () {
    final previous = AttestationPlatformRegistry.instance;

    expect(
      () => AttestationPlatformRegistry.instance =
          UnverifiedAttestationPlatform(),
      throwsA(isA<AssertionError>()),
    );
    expect(AttestationPlatformRegistry.instance, same(previous));
  });
}
