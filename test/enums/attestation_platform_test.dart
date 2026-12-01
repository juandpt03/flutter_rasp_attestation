import 'package:flutter_rasp_attestation/flutter_rasp_attestation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('wire names match the native contract', () {
    expect(AttestationPlatform.values.map((platform) => platform.name), [
      'playIntegrity',
      'appAttest',
      'none',
    ]);
  });
}
