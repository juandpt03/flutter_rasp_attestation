import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_rasp_attestation/flutter_rasp_attestation.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  FlutterRaspAttestation.instance.configure(ExampleConfig.attestation);
  runApp(const AttestationExampleApp());
}

abstract final class ExampleConfig {
  static const String cloudProjectNumberKey = 'CLOUD_PROJECT_NUMBER';
  static const int cloudProjectNumber = int.fromEnvironment(
    cloudProjectNumberKey,
  );
  static final AttestationConfig attestation = cloudProjectNumber > 0
      ? AttestationConfig(androidCloudProjectNumber: cloudProjectNumber)
      : const AttestationConfig();
  static const int demoChallengeLength = 32;
  static const int byteValues = 256;
  static const int tokenPreviewLength = 24;
}

abstract final class ExampleStrings {
  static const String appTitle = 'Attestation example';
  static const String screenTitle = 'Attestation';
  static const String attest = 'Attest';
  static const String attesting = 'Attesting…';
  static const String resetKey = 'Reset key (iOS)';
  static const String status = 'Status';
  static const String platform = 'Platform';
  static const String token = 'Token';
  static const String keyId = 'Key id';
  static const String firstAttestation = 'First attestation';
  static const String errorCode = 'Error code';
  static const String absent = '-';

  static String tokenPreview(String token) {
    final length = min(ExampleConfig.tokenPreviewLength, token.length);
    return '${token.substring(0, length)}… (${token.length} chars)';
  }
}

abstract final class ExampleKeys {
  static const Key attest = Key('attest');
}

abstract final class ExampleLayout {
  static const Color seed = Colors.teal;
  static const EdgeInsets page = EdgeInsets.all(16);
  static const EdgeInsets row = EdgeInsets.symmetric(vertical: 6);
  static const double gap = 8;
  static const double sectionGap = 24;
  static const double labelWidth = 140;
  static const TextStyle label = TextStyle(fontWeight: FontWeight.w600);
}

sealed class AttestationView {
  const AttestationView();
}

final class AttestationIdle extends AttestationView {
  const AttestationIdle();
}

final class AttestationRunning extends AttestationView {
  const AttestationRunning();
}

final class AttestationDone extends AttestationView {
  const AttestationDone(this.result);

  final AttestationResult result;
}

class AttestationExampleApp extends StatelessWidget {
  const AttestationExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: ExampleStrings.appTitle,
      theme: ThemeData(colorSchemeSeed: ExampleLayout.seed),
      home: const AttestationScreen(),
    );
  }
}

class AttestationScreen extends StatefulWidget {
  const AttestationScreen({super.key});

  @override
  State<AttestationScreen> createState() => _AttestationScreenState();
}

class _AttestationScreenState extends State<AttestationScreen> {
  AttestationView _view = const AttestationIdle();

  Uint8List _demoChallenge() {
    final random = Random.secure();
    return Uint8List.fromList(
      List<int>.generate(
        ExampleConfig.demoChallengeLength,
        (_) => random.nextInt(ExampleConfig.byteValues),
      ),
    );
  }

  Future<void> _attest() async {
    setState(() => _view = const AttestationRunning());
    final result = await FlutterRaspAttestation.instance.attest(
      challenge: _demoChallenge(),
    );
    if (!mounted) return;
    setState(() => _view = AttestationDone(result));
  }

  Future<void> _resetKey() async {
    await FlutterRaspAttestation.instance.resetKey();
    if (!mounted) return;
    setState(() => _view = const AttestationIdle());
  }

  @override
  Widget build(BuildContext context) {
    final view = _view;
    final running = view is AttestationRunning;
    return Scaffold(
      appBar: AppBar(title: const Text(ExampleStrings.screenTitle)),
      body: ListView(
        padding: ExampleLayout.page,
        children: [
          FilledButton(
            key: ExampleKeys.attest,
            onPressed: running ? null : _attest,
            child: Text(
              running ? ExampleStrings.attesting : ExampleStrings.attest,
            ),
          ),
          const SizedBox(height: ExampleLayout.gap),
          OutlinedButton(
            onPressed: running ? null : _resetKey,
            child: const Text(ExampleStrings.resetKey),
          ),
          const SizedBox(height: ExampleLayout.sectionGap),
          if (view is AttestationDone) ResultSummary(result: view.result),
        ],
      ),
    );
  }
}

class ResultSummary extends StatelessWidget {
  const ResultSummary({required this.result, super.key});

  final AttestationResult result;

  @override
  Widget build(BuildContext context) {
    final token = result.token;
    return Column(
      children: [
        ResultRow(label: ExampleStrings.status, value: result.status.name),
        ResultRow(label: ExampleStrings.platform, value: result.platform.name),
        ResultRow(
          label: ExampleStrings.token,
          value: token == null
              ? ExampleStrings.absent
              : ExampleStrings.tokenPreview(token),
        ),
        ResultRow(
          label: ExampleStrings.keyId,
          value: result.keyId ?? ExampleStrings.absent,
        ),
        ResultRow(
          label: ExampleStrings.firstAttestation,
          value: result.isFirstAttestation.toString(),
        ),
        ResultRow(
          label: ExampleStrings.errorCode,
          value: result.errorCode ?? ExampleStrings.absent,
        ),
      ],
    );
  }
}

class ResultRow extends StatelessWidget {
  const ResultRow({required this.label, required this.value, super.key});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: ExampleLayout.row,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: ExampleLayout.labelWidth,
            child: Text(label, style: ExampleLayout.label),
          ),
          Expanded(child: SelectableText(value)),
        ],
      ),
    );
  }
}
