import { describe, expect, it } from 'vitest';
import { verifyAttestation } from '../src/apple/attestation.js';
import { appIdHash } from '../src/apple/authenticator-data.js';
import { base64ToBytes, bytesToBase64, sha256, utf8 } from '../src/encoding.js';
import { APPLE_SAMPLE } from './fixtures/apple-sample.js';

async function sampleInput(overrides: Partial<Parameters<typeof verifyAttestation>[0]> = {}) {
  return {
    attestation: APPLE_SAMPLE.attestation,
    keyId: APPLE_SAMPLE.keyId,
    // Apple's sample passed the raw challenge bytes to attestKey as clientDataHash
    // (its expected composite ends with them), so the nonce is SHA-256(authData || challenge).
    clientDataHash: utf8(APPLE_SAMPLE.challenge),
    teamId: APPLE_SAMPLE.teamId,
    bundleId: APPLE_SAMPLE.bundleId,
    now: APPLE_SAMPLE.validAt,
    ...overrides,
  };
}

describe('verifyAttestation with Apple\'s official sample', () => {
  it('accepts the sample and returns the stored material', async () => {
    const verdict = await verifyAttestation(await sampleInput());

    expect(verdict.ok).toBe(true);
    if (!verdict.ok) return;
    expect(bytesToBase64(verdict.attestation.keyId)).toBe(APPLE_SAMPLE.keyId);
    expect(verdict.attestation.publicKey).toHaveLength(65);
    expect(verdict.attestation.publicKey[0]).toBe(0x04);
    expect(verdict.attestation.receipt.length).toBeGreaterThan(0);
    expect(verdict.attestation.environment).toBe('production');
    expect(verdict.attestation.validationCategory).toBe(1);
    expect(verdict.attestation.bundleVersion).toBe('1');
  });

  it('computes the RP ID hash Apple expects', async () => {
    expect(bytesToBase64(await appIdHash(APPLE_SAMPLE.teamId, APPLE_SAMPLE.bundleId))).toBe(
      '9EZtaPketsEGIMt+Y8coMkRoXuHWRntUFg51MXIFfwM=',
    );
  });

  it('rejects a different challenge through the nonce', async () => {
    const verdict = await verifyAttestation(
      await sampleInput({ clientDataHash: await sha256(utf8('another challenge')) }),
    );
    expect(verdict).toMatchObject({ ok: false, failure: 'nonce' });
  });

  it('rejects another app through the RP ID', async () => {
    const verdict = await verifyAttestation(await sampleInput({ teamId: '0987654321' }));
    expect(verdict).toMatchObject({ ok: false, failure: 'rpId' });
  });

  it('rejects a key id that does not match the certificate key', async () => {
    const verdict = await verifyAttestation(await sampleInput({ keyId: bytesToBase64(new Uint8Array(32)) }));
    expect(verdict).toMatchObject({ ok: false, failure: 'keyId' });
  });

  it('rejects the chain outside the certificate validity window', async () => {
    const verdict = await verifyAttestation(await sampleInput({ now: new Date('2026-11-30T00:00:00Z') }));
    expect(verdict).toMatchObject({ ok: false, failure: 'certificateChain' });
  });

  it('rejects a tampered certificate signature', async () => {
    const bytes = base64ToBytes(APPLE_SAMPLE.attestation);
    // Byte 300 falls inside the leaf certificate's signed TBS data.
    bytes[300] = bytes[300]! ^ 0x01;
    const verdict = await verifyAttestation(await sampleInput({ attestation: bytesToBase64(bytes) }));
    expect(verdict).toMatchObject({ ok: false, failure: 'certificateChain' });
  });

  it('rejects input that is not an attestation object', async () => {
    const verdict = await verifyAttestation(await sampleInput({ attestation: bytesToBase64(utf8('nope')) }));
    expect(verdict).toMatchObject({ ok: false, failure: 'format' });
  });
});
