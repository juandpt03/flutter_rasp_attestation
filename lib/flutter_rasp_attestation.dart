/// Server-verifiable app and device attestation for Flutter.
///
/// Produces a Google Play Integrity token on Android and an Apple App
/// Attest attestation or assertion on iOS, bound to a server challenge
/// and optional request data. Your backend verifies it; the app never
/// decides on its own whether it is trustworthy.
library;

export 'package:flutter_rasp_attestation/src/app/app.dart'
    show FlutterRaspAttestation;
export 'package:flutter_rasp_attestation/src/domain/domain.dart'
    show
        AttestationConfig,
        AttestationPlatform,
        AttestationResult,
        AttestationStatus;
