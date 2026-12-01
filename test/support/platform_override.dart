import 'package:flutter_rasp_attestation/src/app/app.dart';
import 'package:flutter_rasp_attestation/src/domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';

T usePlatform<T extends FlutterRaspAttestationPlatform>(T platform) {
  final previous = AttestationPlatformRegistry.instance;
  AttestationPlatformRegistry.instance = platform;
  addTearDown(() => AttestationPlatformRegistry.instance = previous);
  return platform;
}
