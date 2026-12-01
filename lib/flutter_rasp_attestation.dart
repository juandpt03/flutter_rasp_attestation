/// Server-verifiable app and device attestation for Flutter.
///
/// Produces a Google Play Integrity token on Android and an Apple App
/// Attest attestation or assertion on iOS, bound to a server challenge
/// and optional request data. Your backend verifies it; the app never
/// decides on its own whether it is trustworthy.
library;

export 'src/enums/attestation_platform.dart';
export 'src/enums/attestation_status.dart';
export 'src/flutter_rasp_attestation.dart';
export 'src/models/attestation_config.dart';
export 'src/models/attestation_result.dart';
