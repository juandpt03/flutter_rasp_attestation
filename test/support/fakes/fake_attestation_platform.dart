import 'dart:typed_data';

import 'package:flutter_rasp_attestation/src/domain/domain.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class AttestCall {
  AttestCall(this.challenge, this.requestData, this.androidCloudProjectNumber);

  final Uint8List challenge;
  final Uint8List? requestData;
  final int? androidCloudProjectNumber;
}

class FakeAttestationPlatform
    with MockPlatformInterfaceMixin
    implements FlutterRaspAttestationPlatform {
  FakeAttestationPlatform({
    this.result = const AttestationResult(
      status: AttestationStatus.ok,
      platform: AttestationPlatform.playIntegrity,
      token: 'token',
    ),
  });

  AttestationResult result;
  Object? error;
  final List<AttestCall> attestCalls = <AttestCall>[];
  final List<int?> prepareCalls = <int?>[];
  int resetKeyCalls = 0;

  void _throwPending() {
    final failure = error;
    if (failure != null) {
      Error.throwWithStackTrace(failure, StackTrace.current);
    }
  }

  @override
  Future<AttestationResult> attest({
    required Uint8List challenge,
    Uint8List? requestData,
    int? androidCloudProjectNumber,
  }) async {
    attestCalls.add(
      AttestCall(challenge, requestData, androidCloudProjectNumber),
    );
    _throwPending();
    return result;
  }

  @override
  Future<void> prepare({int? androidCloudProjectNumber}) async {
    prepareCalls.add(androidCloudProjectNumber);
    _throwPending();
  }

  @override
  Future<void> resetKey() async {
    resetKeyCalls++;
    _throwPending();
  }
}
