import { describe, expect, it } from 'vitest';
import { isCounterFresh, verifyAssertion } from '../src/apple/assertion.js';
import { appIdHash } from '../src/apple/authenticator-data.js';
import { bytesToBase64, concat, sha256, utf8 } from '../src/encoding.js';
import { encodeCbor, rawToDerSignature } from './fixtures/cbor-encode.js';

const teamId = 'ABCDE12345';
const bundleId = 'com.example.app';

async function deviceKey() {
  const pair = await crypto.subtle.generateKey({ name: 'ECDSA', namedCurve: 'P-256' }, true, ['sign', 'verify']);
  const publicKey = new Uint8Array(await crypto.subtle.exportKey('raw', pair.publicKey));
  return { privateKey: pair.privateKey, publicKey };
}

async function makeAssertion(privateKey: CryptoKey, counter: number, clientDataHash: Uint8Array, rpBundle = bundleId) {
  const counterBytes = new Uint8Array(4);
  new DataView(counterBytes.buffer).setUint32(0, counter);
  // Same shape a real iPhone sends: AT and ED flags set, no credential data,
  // then the extensions map.
  const extensions = encodeCbor(new Map<string, string | Uint8Array>([
    ['apple_bundle_version_01', '1'],
    ['apple_validation_category_01', new Uint8Array([3, 0, 0, 0])],
  ]));
  const authenticatorData = concat(
    await appIdHash(teamId, rpBundle),
    new Uint8Array([0xc0]),
    counterBytes,
    extensions,
  );
  const nonce = await sha256(authenticatorData, clientDataHash);
  const raw = new Uint8Array(await crypto.subtle.sign({ name: 'ECDSA', hash: 'SHA-256' }, privateKey, nonce));
  return bytesToBase64(
    encodeCbor(new Map<string, Uint8Array>([
      ['signature', rawToDerSignature(raw)],
      ['authenticatorData', authenticatorData],
    ])),
  );
}

describe('verifyAssertion', () => {
  it('accepts a valid assertion and returns its counter', async () => {
    const key = await deviceKey();
    const clientDataHash = await sha256(utf8('challenge-and-body'));
    const assertion = await makeAssertion(key.privateKey, 1, clientDataHash);

    const verdict = await verifyAssertion({
      assertion, clientDataHash, publicKey: key.publicKey, previousCounter: 0, teamId, bundleId,
    });

    expect(verdict).toEqual({ ok: true, counter: 1 });
  });

  it('rejects a replayed counter', async () => {
    const key = await deviceKey();
    const clientDataHash = await sha256(utf8('x'));
    const assertion = await makeAssertion(key.privateKey, 5, clientDataHash);

    const verdict = await verifyAssertion({
      assertion, clientDataHash, publicKey: key.publicKey, previousCounter: 5, teamId, bundleId,
    });

    expect(verdict).toMatchObject({ ok: false, failure: 'counter' });
  });

  it('rejects a different request through the signature', async () => {
    const key = await deviceKey();
    const assertion = await makeAssertion(key.privateKey, 1, await sha256(utf8('original')));

    const verdict = await verifyAssertion({
      assertion,
      clientDataHash: await sha256(utf8('tampered')),
      publicKey: key.publicKey,
      previousCounter: 0,
      teamId,
      bundleId,
    });

    expect(verdict).toMatchObject({ ok: false, failure: 'signature' });
  });

  it('rejects a signature from another key', async () => {
    const signer = await deviceKey();
    const stored = await deviceKey();
    const clientDataHash = await sha256(utf8('x'));
    const assertion = await makeAssertion(signer.privateKey, 1, clientDataHash);

    const verdict = await verifyAssertion({
      assertion, clientDataHash, publicKey: stored.publicKey, previousCounter: 0, teamId, bundleId,
    });

    expect(verdict).toMatchObject({ ok: false, failure: 'signature' });
  });

  it('rejects another app through the RP ID', async () => {
    const key = await deviceKey();
    const clientDataHash = await sha256(utf8('x'));
    const assertion = await makeAssertion(key.privateKey, 1, clientDataHash, 'com.other.app');

    const verdict = await verifyAssertion({
      assertion, clientDataHash, publicKey: key.publicKey, previousCounter: 0, teamId, bundleId,
    });

    expect(verdict).toMatchObject({ ok: false, failure: 'rpId' });
  });

  it('rejects malformed input', async () => {
    const key = await deviceKey();
    const verdict = await verifyAssertion({
      assertion: bytesToBase64(utf8('garbage')),
      clientDataHash: new Uint8Array(32),
      publicKey: key.publicKey,
      previousCounter: 0,
      teamId,
      bundleId,
    });

    expect(verdict).toMatchObject({ ok: false, failure: 'format' });
  });
});

describe('isCounterFresh', () => {
  it('only accepts strictly increasing counters', () => {
    expect(isCounterFresh(1, 0)).toBe(true);
    expect(isCounterFresh(8, 7)).toBe(true);
    expect(isCounterFresh(7, 7)).toBe(false);
    expect(isCounterFresh(6, 7)).toBe(false);
    expect(isCounterFresh(0, 0)).toBe(false);
  });
});
