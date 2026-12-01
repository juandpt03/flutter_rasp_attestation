# Decisions

The code carries no comments. This file keeps the reasons that names alone
do not explain.

## Layout

- `lib/src/domain/` holds the public models (`entities/`), the enums and the
  platform contract (`gateways/`). It is pure Dart.
- `lib/src/infrastructure/` holds the Pigeon implementation, the generated
  channel code and the codec that turns channel messages into results.
- `lib/src/app/` holds the `FlutterRaspAttestation` facade and the registry
  that selects the platform implementation, Pigeon by default. The contract
  never references its implementation.
- The public API is only what `lib/flutter_rasp_attestation.dart` exports.
- The platform contract is an abstract class because `PlatformInterface`
  must be extended, not implemented.
- Nullable public values mean "absent", never "unknown": `token` exists only
  for `ok`, `keyId` only on iOS, `errorCode` only on failures,
  `androidCloudProjectNumber` only when Android is configured, and
  `requestData` only when the request has a body.

## Binding

- Both platforms bind `SHA-256(challenge || requestData)`. Empty request data
  equals no request data.
- Play Integrity takes the hash as text, so Android sends base64url without
  padding: 43 characters, well under its 500-byte limit.
- The Kotlin tests and the verifier tests use the same vectors, so the plugin
  and a backend cannot drift apart.

## Channel contract

- Status and platform travel as their enum names. An unknown status decodes
  to `failed` and an unknown platform to the running one, so a newer native
  side never breaks an older Dart side.
- A token and the first-attestation flag are kept only for `ok`, so a caller
  can trust `token != null`. The key id is kept on failures for diagnostics.

## Android

- The token provider is prepared lazily and cached per Cloud project number.
  A provider whose preparation failed is never reused.
- Google expires providers. On `INTEGRITY_TOKEN_PROVIDER_INVALID` (-19) the
  request is retried once with a fresh provider.
- Without a Cloud project number the result is `unsupported` with
  `MISSING_CLOUD_PROJECT_NUMBER`, since Play Integrity cannot be called.
- Missing or outdated Play components map to `unavailable`, throttling to
  `rateLimited`, everything else to `failed`. An unnamed code is reported as
  its number.

## iOS

- Attestation runs one flow at a time, so two first calls never create two
  keys.
- The key id is stored in the Keychain for this device only. A key cannot be
  recovered once its id is lost, and it does not survive a reinstall, a
  device migration or a backup restore.
- Following Apple's guidance, a failed attestation keeps the key only for
  `serverUnavailable` (retry later with the same key) and discards it for any
  other error. `invalidKey` is retried once with a new key.

## Verifier

- The Apple App Attestation Root CA is pinned in `verifier/src/apple/root-ca.ts`.
  Source: <https://www.apple.com/certificateauthority/Apple_App_Attestation_Root_CA.pem>,
  linked from <https://www.apple.com/certificateauthority/private/>, fetched
  2026-11-30. SHA-256 fingerprint
  `1C:B9:82:3B:A2:8B:A6:AD:2D:33:A0:06:94:1D:E2:AE:4F:51:3E:F1:D4:E8:31:B9:F7:E0:FA:7B:62:42:C9:32`.
  Valid until 2045-03-15. Replace it if Apple rotates the root.
- Both `appattestdevelop` and `appattestsandbox` are accepted as the
  development AAGUID. Apple's validation guide documents the first and
  "Preparing to use the App Attest service" documents the second for the same
  sandbox environment.
- Only attestations carry attested credential data. Real assertions also set
  the AT flag but go straight to the extensions map, so the caller states
  which of the two it is parsing instead of trusting the flag. The extensions
  map is read whenever bytes remain, because App Attest does not always set
  the ED flag.
- The nonce extension is `SEQUENCE { [1] { OCTET STRING } }`; the verifier
  takes its single octet string.
- Web Crypto expects ECDSA signatures as `r || s`, while X.509 and App Attest
  use DER, so signatures are converted before verification.
- Byte comparison does not stop at the first difference, to avoid timing
  leaks.
- The CBOR decoder supports definite-length items only, which is all App
  Attest emits.
- Assertion counters must strictly increase. An equal or lower counter means
  a replay or a cloned key.
- The attestation tests run Apple's official sample from the Attestation
  Object Validation Guide. Its leaf certificate is valid from
  2026-04-20T18:13:12Z to 2026-04-23T18:13:12Z, so the tests fix the date
  inside that window. The sample passed the raw challenge bytes as
  `clientDataHash`, so its nonce is `SHA-256(authData || challenge)`.

## Example

- The example builds its challenge on the device only to stay self-contained.
  A real app must use a single-use challenge issued by its server.
