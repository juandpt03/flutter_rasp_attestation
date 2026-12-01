import 'package:flutter_rasp_attestation/flutter_rasp_attestation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('isOk is true only for the ok status', () {
    for (final status in AttestationStatus.values) {
      final result = AttestationResult(
        status: status,
        platform: AttestationPlatform.appAttest,
      );

      expect(result.isOk, status == AttestationStatus.ok);
    }
  });

  test('defaults to not being a first attestation', () {
    const result = AttestationResult(
      status: AttestationStatus.failed,
      platform: AttestationPlatform.playIntegrity,
    );

    expect(result.isFirstAttestation, isFalse);
    expect(result.token, isNull);
    expect(result.keyId, isNull);
    expect(result.errorCode, isNull);
  });

  test('compares by value', () {
    const a = AttestationResult(
      status: AttestationStatus.ok,
      platform: AttestationPlatform.appAttest,
      token: 't',
      keyId: 'k',
      isFirstAttestation: true,
    );
    const b = AttestationResult(
      status: AttestationStatus.ok,
      platform: AttestationPlatform.appAttest,
      token: 't',
      keyId: 'k',
      isFirstAttestation: true,
    );

    expect(a, b);
    expect(a.hashCode, b.hashCode);
    expect(
      a,
      isNot(
        const AttestationResult(
          status: AttestationStatus.ok,
          platform: AttestationPlatform.appAttest,
          token: 't',
          keyId: 'k',
        ),
      ),
    );
  });

  test('toString does not leak the token', () {
    const result = AttestationResult(
      status: AttestationStatus.ok,
      platform: AttestationPlatform.playIntegrity,
      token: 'secret-token-value',
    );

    expect(result.toString(), isNot(contains('secret-token-value')));
    expect(result.toString(), contains('18 chars'));
  });
}
