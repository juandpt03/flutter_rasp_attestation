import 'package:flutter_test/flutter_test.dart';

import 'entities/main_tests.dart' as entities_main;
import 'enums/main_tests.dart' as enums_main;
import 'gateways/main_tests.dart' as gateways_main;

void main() {
  group('entities', entities_main.main);
  group('enums', enums_main.main);
  group('gateways', gateways_main.main);
}
