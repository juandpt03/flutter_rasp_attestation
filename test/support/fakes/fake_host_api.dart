import 'package:flutter_rasp_attestation/src/infrastructure/infrastructure.dart';

class FakeHostApi extends FlutterRaspAttestationHostApi {
  FakeHostApi(this.response);

  AttestResultMessage response;
  final List<AttestRequestMessage> requests = <AttestRequestMessage>[];
  final List<int?> prepareCalls = <int?>[];
  int resetKeyCalls = 0;

  @override
  Future<AttestResultMessage> attest(AttestRequestMessage request) async {
    requests.add(request);
    return response;
  }

  @override
  Future<void> prepare(int? androidCloudProjectNumber) async {
    prepareCalls.add(androidCloudProjectNumber);
  }

  @override
  Future<void> resetKey() async {
    resetKeyCalls++;
  }
}
