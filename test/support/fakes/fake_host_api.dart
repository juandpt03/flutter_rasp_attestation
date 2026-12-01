import 'package:flutter_rasp_attestation/src/generated/attestation_api.g.dart';

class FakeHostApi extends FlutterRaspAttestationHostApi {
  FakeHostApi(this.response);

  AttestResultMessage response;
  AttestRequestMessage? lastRequest;
  final List<int?> prepareCalls = <int?>[];
  int resetKeyCalls = 0;

  @override
  Future<AttestResultMessage> attest(AttestRequestMessage request) async {
    lastRequest = request;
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
