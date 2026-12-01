import 'package:flutter_test/flutter_test.dart';

import 'attestation_platform_registry_test.dart'
    as attestation_platform_registry_test;
import 'flutter_rasp_attestation_test.dart' as flutter_rasp_attestation_test;

void main() {
  group(
    'attestation_platform_registry_test',
    attestation_platform_registry_test.main,
  );
  group('flutter_rasp_attestation_test', flutter_rasp_attestation_test.main);
}
