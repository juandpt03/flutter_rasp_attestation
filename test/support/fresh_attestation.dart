import 'package:flutter_rasp_attestation/flutter_rasp_attestation.dart';
import 'package:flutter_test/flutter_test.dart';

FlutterRaspAttestation freshAttestation() {
  final attestation = FlutterRaspAttestation.instance..resetForTesting();
  addTearDown(attestation.resetForTesting);
  return attestation;
}
