## 1.0.1

- Internal restructure of the Dart code into clear layers, with stricter
  analysis and an architecture test. No API or behavior change.
- README explains how to run the example with a Cloud project number.
- Reference verifier: real App Attest assertions are now accepted (they
  set the attested-data flag without carrying credential data).

## 1.0.0

- First release.
- `FlutterRaspAttestation.attest()` returns server-verifiable evidence bound
  to a server challenge and optional request data: a Play Integrity token
  (standard requests) on Android, an App Attest attestation or assertion on
  iOS.
- Typed `AttestationResult` with `ok`, `unsupported`, `unavailable`,
  `rateLimited` and `failed` statuses; availability problems never throw.
- `prepare()` warms up the Android token provider; `resetKey()` makes iOS
  attest a new key.
- Reference server verifier (TypeScript, Web Crypto) in the repository's
  `verifier/` folder.
