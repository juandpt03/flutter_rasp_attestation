import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_rasp_attestation/flutter_rasp_attestation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

bool get _isIosSimulator =>
    Platform.isIOS && Platform.environment.containsKey('SIMULATOR_UDID');

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('App Attest is unsupported on the iOS simulator', (tester) async {
    final result = await FlutterRaspAttestation.instance.attest(
      challenge: Uint8List(32),
    );

    expect(result.status, AttestationStatus.unsupported);
    expect(result.platform, AttestationPlatform.appAttest);
    expect(result.token, isNull);
  }, skip: !_isIosSimulator);

  testWidgets('returns a typed result without throwing', (tester) async {
    final result = await FlutterRaspAttestation.instance.attest(
      challenge: Uint8List(32),
    );

    expect(result.platform, isNot(AttestationPlatform.none));
    if (result.isOk) expect(result.token, isNotEmpty);
  });
}
