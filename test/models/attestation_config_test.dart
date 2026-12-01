import 'package:flutter_rasp_attestation/flutter_rasp_attestation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('defaults to no Android Cloud project number', () {
    expect(const AttestationConfig().androidCloudProjectNumber, isNull);
  });

  test('keeps the Android Cloud project number', () {
    const config = AttestationConfig(androidCloudProjectNumber: 123456789012);

    expect(config.androidCloudProjectNumber, 123456789012);
  });

  test('compares by value', () {
    expect(
      const AttestationConfig(androidCloudProjectNumber: 42),
      const AttestationConfig(androidCloudProjectNumber: 42),
    );
    expect(
      const AttestationConfig(androidCloudProjectNumber: 42).hashCode,
      const AttestationConfig(androidCloudProjectNumber: 42).hashCode,
    );
    expect(
      const AttestationConfig(androidCloudProjectNumber: 42),
      isNot(const AttestationConfig()),
    );
  });

  test('rejects a non-positive project number in debug builds', () {
    expect(
      () => AttestationConfig(androidCloudProjectNumber: int.parse('0')),
      throwsA(isA<AssertionError>()),
    );
  });

  test('describes itself', () {
    expect(
      const AttestationConfig(androidCloudProjectNumber: 7).toString(),
      'AttestationConfig(androidCloudProjectNumber: 7)',
    );
  });
}
