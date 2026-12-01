import 'package:flutter_test/flutter_test.dart';

import 'attestation_config_test.dart' as attestation_config_test;
import 'attestation_result_test.dart' as attestation_result_test;

void main() {
  group('attestation_config_test', attestation_config_test.main);
  group('attestation_result_test', attestation_result_test.main);
}
