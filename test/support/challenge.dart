import 'dart:typed_data';

Uint8List bytesOfLength(int length) =>
    Uint8List.fromList(List<int>.generate(length, (index) => index));
