# Reference verifier

Server-side checks for the tokens produced by `flutter_rasp_attestation`, in
TypeScript with Web Crypto only, so it runs on Cloudflare Workers, Deno, Bun
or Node 20+. It is a reference to read and adapt, not a hosted service, and it
is not part of the pub package.

```bash
npm install
npm test          # vitest, offline
npm run typecheck # no Node-only APIs allowed
```

## The binding

The app sends `challenge` (issued by your server, single use) and optionally
`requestData` (for example the exact request body). Both platforms bind
`SHA-256(challenge || requestData)`:

- Android puts it in Play Integrity `requestHash` as base64url without padding:
  `androidRequestHash(challenge, requestData)`.
- iOS uses it as App Attest `clientDataHash`: `bindingHash(challenge, requestData)`.

Recompute it from what the server received, never from values the client sends.

## Android: Play Integrity

```ts
const verdict = await verifyPlayIntegrityToken({
  token: result.token,
  serviceAccount: JSON.parse(env.PLAY_INTEGRITY_SERVICE_ACCOUNT),
  policy: {
    packageName: 'com.example.app',
    requestHash: await androidRequestHash(challenge, body),
  },
});
if (!verdict.ok) console.log(verdict.failures);
```

It exchanges a service-account JWT for an OAuth token (scope
`playintegrity`), calls `decodeIntegrityToken`, and checks the request hash,
package name, token age (2 minutes by default), `PLAY_RECOGNIZED`, device
integrity (`MEETS_DEVICE_INTEGRITY` by default) and `LICENSED`. Every check is
reported in `failures`, so you can apply tiered policy instead of a hard deny.
The service account needs access to the Cloud project linked in Play Console.

## iOS: App Attest

First call (`isFirstAttestation == true`):

```ts
const verdict = await verifyAttestation({
  attestation: result.token,
  keyId: result.keyId,
  clientDataHash: await bindingHash(challenge, body),
  teamId: 'ABCDE12345',
  bundleId: 'com.example.app',
});
// Store verdict.attestation.publicKey, receipt and counter 0 for (user, keyId).
```

Following calls:

```ts
const verdict = await verifyAssertion({
  assertion: result.token,
  clientDataHash: await bindingHash(challenge, body),
  publicKey: stored.publicKey,
  previousCounter: stored.counter,
  teamId: 'ABCDE12345',
  bundleId: 'com.example.app',
});
// Persist verdict.counter with a compare-and-set on stored.counter.
```

The attestation check validates the `x5c` chain against the pinned Apple App
Attestation Root CA (`src/apple/root-ca.ts`, source and fingerprint in
[`docs/decisions.md`](../docs/decisions.md)), the nonce in
extension `1.2.840.113635.100.8.2`, the key id, RP ID, counter 0, AAGUID and
credential id. Development keys are reported as `environment: 'development'`;
keep them apart from production keys. If the server does not know a key id,
answer so the app calls `resetKey()` and attests again.

The tests run Apple's official sample attestation from the
[Attestation Object Validation Guide](https://developer.apple.com/documentation/devicecheck/attestation-object-validation-guide)
at a date inside its certificate validity window.
