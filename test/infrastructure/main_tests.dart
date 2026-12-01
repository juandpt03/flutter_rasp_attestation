import 'package:flutter_test/flutter_test.dart';

import 'codec/main_tests.dart' as codec_main;
import 'repositories/main_tests.dart' as repositories_main;

void main() {
  group('codec', codec_main.main);
  group('repositories', repositories_main.main);
}
