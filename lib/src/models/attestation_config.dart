import 'package:flutter/foundation.dart';

/// Settings for [FlutterRaspAttestation.configure].
@immutable
class AttestationConfig {
  /// Creates a configuration.
  const AttestationConfig({this.androidCloudProjectNumber})
    : assert(
        androidCloudProjectNumber == null || androidCloudProjectNumber > 0,
        'androidCloudProjectNumber must be positive',
      );

  /// Google Cloud project number where the Play Integrity API is enabled,
  /// shown under "Project info" in the Google Cloud console. Required on
  /// Android; without it [AttestationStatus.unsupported] is returned.
  final int? androidCloudProjectNumber;

  @override
  bool operator ==(Object other) =>
      other is AttestationConfig &&
      other.androidCloudProjectNumber == androidCloudProjectNumber;

  @override
  int get hashCode => androidCloudProjectNumber.hashCode;

  @override
  String toString() =>
      'AttestationConfig(androidCloudProjectNumber: $androidCloudProjectNumber)';
}
