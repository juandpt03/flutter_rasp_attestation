import 'package:flutter_test/flutter_test.dart';

import 'codec/main_tests.dart' as codec_main;
import 'enums/main_tests.dart' as enums_main;
import 'flutter_rasp_attestation_pigeon_test.dart'
    as flutter_rasp_attestation_pigeon_test;
import 'flutter_rasp_attestation_test.dart' as flutter_rasp_attestation_test;
import 'models/main_tests.dart' as models_main;

void main() {
  group('codec', codec_main.main);
  group('enums', enums_main.main);
  group(
    'flutter_rasp_attestation_pigeon_test',
    flutter_rasp_attestation_pigeon_test.main,
  );
  group('flutter_rasp_attestation_test', flutter_rasp_attestation_test.main);
  group('models', models_main.main);
}
