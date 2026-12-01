import 'package:flutter_rasp_attestation/flutter_rasp_attestation.dart';
import 'package:flutter_test/flutter_test.dart';

FlutterRaspAttestation freshAttestation() {
  final attestation = FlutterRaspAttestation.instance;
  // ignore: invalid_use_of_visible_for_testing_member
  attestation.resetForTesting();
  // ignore: invalid_use_of_visible_for_testing_member
  addTearDown(attestation.resetForTesting);
  return attestation;
}
