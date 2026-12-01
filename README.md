# flutter_rasp_attestation

Server-verifiable attestation for Flutter apps. It asks Google Play Integrity
(Android) or Apple App Attest (iOS) for evidence that the request comes from
your genuine app on a genuine device, and binds that evidence to one specific
request. Your backend verifies it; the app never decides on its own.

It complements [flutter_rasp](https://pub.dev/packages/flutter_rasp): on-device
checks run where an attacker has control, while this evidence is signed by
Google or Apple and cannot be produced on the device.

| Platform | Provider | Minimum |
|---|---|---|
| Android | Play Integrity API, standard requests | API 24, Google Play Store and Play services |
| iOS | App Attest (DeviceCheck) | iOS 15, physical device |

## Setup

### Android

1. In Play Console, open your app, go to **Protected with Play**, select
   **Get started** next to **Play Integrity API** and **Link Cloud project**.
   Linking enables the Play Integrity API in that Google Cloud project.
2. Note the Cloud **project number** (Google Cloud console, Project info) and
   pass it to `AttestationConfig`.
3. Create a service account in the same Cloud project for your backend.

Tokens report `PLAY_RECOGNIZED` only for builds installed from Google Play
(an internal testing track works). The default quota is 10,000 requests per
day per Cloud project, shared by warm-ups and tokens. Devices without Google
Play return `unavailable`.

### iOS

1. In Xcode, add the **App Attest** capability to the Runner target.
2. Set the `com.apple.developer.devicecheck.appattest-environment` entitlement
   to `development` (sandbox) or `production`. TestFlight, App Store and
   Enterprise builds always use production.

The simulator and devices without the Secure Enclave return `unsupported`.
Apple asks to roll App Attest out gradually to a large user base.

## Usage

```dart
import 'package:flutter_rasp_attestation/flutter_rasp_attestation.dart';

FlutterRaspAttestation.instance.configure(
  const AttestationConfig(androidCloudProjectNumber: 123456789012),
);

// 1. Get a fresh, single-use challenge (>= 16 bytes) from your server.
// 2. Attest, binding the exact body you are about to send.
final result = await FlutterRaspAttestation.instance.attest(
  challenge: challenge,
  requestData: body,
);

// 3. Send the evidence with the request; the server decides.
if (result.isOk) {
  headers['X-Attestation'] = result.token!;
  if (result.keyId != null) headers['X-Attestation-Key'] = result.keyId!;
  headers['X-Attestation-First'] = '${result.isFirstAttestation}';
} else {
  headers['X-Attestation-Status'] = result.status.name;
}
```

`attest()` throws only an `ArgumentError` for a challenge shorter than 16
bytes. Everything else is a status:

| Status | Meaning |
|---|---|
| `ok` | `token` holds the evidence. |
| `unsupported` | No attestation here: simulator, older device, other platform, or no Cloud project number. |
| `unavailable` | Play Store or Play services missing or outdated, or Apple's server unreachable. |
| `rateLimited` | Throttled by Google. Retry later. |
| `failed` | Any other error; see `errorCode`. |

`prepare()` warms up Android so the first token is fast; call it shortly
before you need a token, not on every launch. `resetKey()` makes iOS attest a
new key, for example when your backend no longer knows the current one.

## Example

The example app attests with a challenge generated on the device. Pass your
Cloud project number to try it on Android:

```bash
cd example
flutter run --dart-define=CLOUD_PROJECT_NUMBER=123456789012
```

## What the backend must verify

The binding is `SHA-256(challenge || requestData)`. Android sends it as
`requestHash` (base64url, no padding); iOS uses it as `clientDataHash`.
Recompute it from the challenge you issued and the request you received.

- **Android:** decode the token with Google's `decodeIntegrityToken`, then
  check `requestHash`, package name, token age, `PLAY_RECOGNIZED`, device
  integrity and licensing.
- **iOS, first call:** verify the attestation (certificate chain to Apple's
  App Attest root, nonce, key id, App ID, counter, environment) and store the
  public key for that user and device.
- **iOS, later calls:** verify the assertion signature with the stored key and
  require a counter higher than the last one.
- Reject challenges that were already used or have expired.

A reference verifier in TypeScript (Web Crypto only, runs on Cloudflare
Workers) lives in the
[`verifier/`](https://github.com/juandpt03/flutter_rasp_attestation/tree/main/verifier)
folder of the repository.

## License

MIT
