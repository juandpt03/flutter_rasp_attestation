// ignore: implementation_imports
import 'package:flutter_rasp_attestation/src/flutter_rasp_attestation_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';

T usePlatform<T extends FlutterRaspAttestationPlatform>(T platform) {
  final previous = FlutterRaspAttestationPlatform.instance;
  FlutterRaspAttestationPlatform.instance = platform;
  addTearDown(() => FlutterRaspAttestationPlatform.instance = previous);
  return platform;
}
