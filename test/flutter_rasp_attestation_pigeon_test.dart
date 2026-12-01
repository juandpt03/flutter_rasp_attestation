import 'dart:typed_data';

import 'package:flutter_rasp_attestation/flutter_rasp_attestation.dart';
import 'package:flutter_rasp_attestation/src/flutter_rasp_attestation_pigeon.dart';
import 'package:flutter_rasp_attestation/src/generated/attestation_api.g.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/challenge.dart';
import 'support/fakes/fake_host_api.dart';

FakeHostApi okHostApi() => FakeHostApi(
  AttestResultMessage(
    status: 'ok',
    platform: 'playIntegrity',
    token: 'jwe',
    isFirstAttestation: false,
  ),
);

void main() {
  test('sends challenge, request data and project number', () async {
    final hostApi = okHostApi();
    final platform = PigeonFlutterRaspAttestation(hostApi: hostApi);
    final challenge = bytesOfLength(32);
    final requestData = Uint8List.fromList([1, 2, 3]);

    await platform.attest(
      challenge: challenge,
      requestData: requestData,
      androidCloudProjectNumber: 99,
    );

    final request = hostApi.lastRequest!;
    expect(request.challenge, challenge);
    expect(request.requestData, requestData);
    expect(request.androidCloudProjectNumber, 99);
  });

  test('decodes the native result', () async {
    final platform = PigeonFlutterRaspAttestation(hostApi: okHostApi());

    final result = await platform.attest(challenge: bytesOfLength(16));

    expect(
      result,
      const AttestationResult(
        status: AttestationStatus.ok,
        platform: AttestationPlatform.playIntegrity,
        token: 'jwe',
      ),
    );
  });

  test('forwards prepare and resetKey', () async {
    final hostApi = okHostApi();
    final platform = PigeonFlutterRaspAttestation(hostApi: hostApi);

    await platform.prepare(androidCloudProjectNumber: 5);
    await platform.prepare();
    await platform.resetKey();

    expect(hostApi.prepareCalls, [5, null]);
    expect(hostApi.resetKeyCalls, 1);
  });
}
