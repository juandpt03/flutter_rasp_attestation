import 'package:flutter_test/flutter_test.dart';

import 'attestation_platform_test.dart' as attestation_platform_test;
import 'attestation_status_test.dart' as attestation_status_test;

void main() {
  group('attestation_platform_test', attestation_platform_test.main);
  group('attestation_status_test', attestation_status_test.main);
}
