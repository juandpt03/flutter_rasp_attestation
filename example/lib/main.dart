import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_rasp_attestation/flutter_rasp_attestation.dart';
import 'package:material_ui/material_ui.dart';

/// Pass your own value with
/// `--dart-define=CLOUD_PROJECT_NUMBER=<number>` to attest on Android.
const int _cloudProjectNumber = int.fromEnvironment('CLOUD_PROJECT_NUMBER');

void main() {
  FlutterRaspAttestation.instance.configure(
    AttestationConfig(
      androidCloudProjectNumber: _cloudProjectNumber > 0
          ? _cloudProjectNumber
          : null,
    ),
  );
  runApp(const AttestationExampleApp());
}

class AttestationExampleApp extends StatelessWidget {
  const AttestationExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Attestation example',
      theme: ThemeData(colorSchemeSeed: Colors.teal),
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
  AttestationResult? _result;
  bool _running = false;

  // A real app must use a single-use challenge issued by its server.
  Uint8List _randomChallenge() {
    final random = Random.secure();
    return Uint8List.fromList(
      List<int>.generate(32, (_) => random.nextInt(256)),
    );
  }

  Future<void> _attest() async {
    setState(() => _running = true);
    final result = await FlutterRaspAttestation.instance.attest(
      challenge: _randomChallenge(),
    );
    if (!mounted) return;
    setState(() {
      _result = result;
      _running = false;
    });
  }

  Future<void> _resetKey() async {
    await FlutterRaspAttestation.instance.resetKey();
    if (!mounted) return;
    setState(() => _result = null);
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    final token = result?.token;
    return Scaffold(
      appBar: AppBar(title: const Text('Attestation')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          FilledButton(
            key: const Key('attest'),
            onPressed: _running ? null : _attest,
            child: Text(_running ? 'Attesting…' : 'Attest'),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: _running ? null : _resetKey,
            child: const Text('Reset key (iOS)'),
          ),
          const SizedBox(height: 24),
          if (result != null) ...[
            _Row(label: 'Status', value: result.status.name),
            _Row(label: 'Platform', value: result.platform.name),
            _Row(
              label: 'Token',
              value: token == null
                  ? '-'
                  : '${token.substring(0, min(24, token.length))}… '
                        '(${token.length} chars)',
            ),
            _Row(label: 'Key id', value: result.keyId ?? '-'),
            _Row(
              label: 'First attestation',
              value: result.isFirstAttestation.toString(),
            ),
            _Row(label: 'Error code', value: result.errorCode ?? '-'),
          ],
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(child: SelectableText(value)),
        ],
      ),
    );
  }
}
