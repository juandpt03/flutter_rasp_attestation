import { describe, expect, it } from 'vitest';
import {
  type IntegrityPayload,
  type PlayIntegrityPolicy,
  evaluatePlayIntegrity,
  verifyPlayIntegrityToken,
} from '../src/android/play-integrity.js';
import { bytesToBase64 } from '../src/encoding.js';

const now = Date.parse('2026-11-30T12:00:00Z');
const packageName = 'com.example.app';
const requestHash = '4wHDczMFy5ghAKjERGdSTUTokuT-L1kpbjjHi9-UC0c';

function payload(overrides: Partial<IntegrityPayload> = {}): IntegrityPayload {
  return {
    requestDetails: { requestPackageName: packageName, requestHash, timestampMillis: String(now - 5_000) },
    appIntegrity: {
      appRecognitionVerdict: 'PLAY_RECOGNIZED',
      packageName,
      certificateSha256Digest: ['cert-digest'],
      versionCode: '42',
    },
    deviceIntegrity: { deviceRecognitionVerdict: ['MEETS_DEVICE_INTEGRITY'] },
    accountDetails: { appLicensingVerdict: 'LICENSED' },
    ...overrides,
  };
}

const policy: PlayIntegrityPolicy = { packageName, requestHash, now };

describe('evaluatePlayIntegrity', () => {
  it('accepts a fresh, matching, recognized and licensed verdict', () => {
    const verdict = evaluatePlayIntegrity(payload(), policy);

    expect(verdict.ok).toBe(true);
    expect(verdict.failures).toEqual([]);
    expect(verdict.deviceIntegrity).toBe('device');
  });

  it('rejects a request hash from another request', () => {
    const verdict = evaluatePlayIntegrity(payload(), { ...policy, requestHash: 'other' });
    expect(verdict.failures).toEqual(['requestHash']);
  });

  it('rejects another package', () => {
    const verdict = evaluatePlayIntegrity(payload(), { ...policy, packageName: 'com.evil.app' });
    expect(verdict.failures).toContain('packageName');
  });

  it('rejects stale and future tokens', () => {
    expect(evaluatePlayIntegrity(payload(), { ...policy, now: now + 10 * 60_000 }).failures).toEqual(['stale']);
    expect(evaluatePlayIntegrity(payload(), { ...policy, now: now - 10 * 60_000 }).failures).toEqual(['stale']);
    const missing = payload({ requestDetails: { requestPackageName: packageName, requestHash } });
    expect(evaluatePlayIntegrity(missing, policy).failures).toEqual(['stale']);
  });

  it('rejects unrecognized app versions', () => {
    const verdict = evaluatePlayIntegrity(
      payload({ appIntegrity: { appRecognitionVerdict: 'UNRECOGNIZED_VERSION' } }),
      policy,
    );
    expect(verdict.failures).toEqual(['appNotRecognized']);
    expect(verdict.appRecognitionVerdict).toBe('UNRECOGNIZED_VERSION');
  });

  it('checks the signing certificate allow-list when given', () => {
    expect(evaluatePlayIntegrity(payload(), { ...policy, certificateSha256Digests: ['cert-digest'] }).ok).toBe(true);
    expect(evaluatePlayIntegrity(payload(), { ...policy, certificateSha256Digests: ['other'] }).failures).toEqual([
      'certificate',
    ]);
  });

  it('grades device integrity and applies the minimum', () => {
    const basic = payload({ deviceIntegrity: { deviceRecognitionVerdict: ['MEETS_BASIC_INTEGRITY'] } });
    expect(evaluatePlayIntegrity(basic, policy).failures).toEqual(['deviceIntegrity']);
    expect(evaluatePlayIntegrity(basic, { ...policy, minimumDeviceIntegrity: 'basic' }).ok).toBe(true);

    const none = payload({ deviceIntegrity: { deviceRecognitionVerdict: [] } });
    expect(evaluatePlayIntegrity(none, policy).deviceIntegrity).toBe('none');

    const strong = payload({
      deviceIntegrity: {
        deviceRecognitionVerdict: ['MEETS_BASIC_INTEGRITY', 'MEETS_DEVICE_INTEGRITY', 'MEETS_STRONG_INTEGRITY'],
      },
    });
    expect(evaluatePlayIntegrity(strong, { ...policy, minimumDeviceIntegrity: 'strong' }).deviceIntegrity).toBe('strong');
  });

  it('requires a licensed install unless disabled', () => {
    const sideloaded = payload({ accountDetails: { appLicensingVerdict: 'UNLICENSED' } });
    expect(evaluatePlayIntegrity(sideloaded, policy).failures).toEqual(['unlicensed']);
    expect(evaluatePlayIntegrity(sideloaded, { ...policy, requireLicensed: false }).ok).toBe(true);
  });

  it('fails closed on an empty payload', () => {
    const verdict = evaluatePlayIntegrity({}, policy);
    expect(verdict.ok).toBe(false);
    expect(verdict.failures).toEqual(
      expect.arrayContaining(['requestHash', 'packageName', 'stale', 'appNotRecognized', 'deviceIntegrity', 'unlicensed']),
    );
  });
});

describe('verifyPlayIntegrityToken', () => {
  it('exchanges a service-account JWT and decodes the token through Google', async () => {
    const pair = await crypto.subtle.generateKey(
      { name: 'RSASSA-PKCS1-v1_5', modulusLength: 2048, publicExponent: new Uint8Array([1, 0, 1]), hash: 'SHA-256' },
      true,
      ['sign', 'verify'],
    );
    const pkcs8 = new Uint8Array(await crypto.subtle.exportKey('pkcs8', pair.privateKey));
    const privateKey = `-----BEGIN PRIVATE KEY-----\n${bytesToBase64(pkcs8)}\n-----END PRIVATE KEY-----\n`;
    const calls: Array<{ url: string; init: RequestInit }> = [];
    const fakeFetch = (async (url: string, init: RequestInit) => {
      calls.push({ url, init });
      if (url === 'https://oauth2.googleapis.com/token') {
        return Response.json({ access_token: 'access-token' });
      }
      return Response.json({ tokenPayloadExternal: payload() });
    }) as unknown as typeof fetch;

    const verdict = await verifyPlayIntegrityToken({
      token: 'integrity-token',
      serviceAccount: { client_email: 'verifier@project.iam.gserviceaccount.com', private_key: privateKey },
      policy,
      fetch: fakeFetch,
    });

    expect(verdict.ok).toBe(true);
    expect(calls).toHaveLength(2);

    const form = new URLSearchParams(calls[0]!.init.body as string);
    expect(form.get('grant_type')).toBe('urn:ietf:params:oauth:grant-type:jwt-bearer');
    const [header, claims, signature] = form.get('assertion')!.split('.');
    const decode = (part: string) => JSON.parse(atob(part.replace(/-/g, '+').replace(/_/g, '/')));
    expect(decode(header!)).toEqual({ alg: 'RS256', typ: 'JWT' });
    expect(decode(claims!)).toMatchObject({
      iss: 'verifier@project.iam.gserviceaccount.com',
      scope: 'https://www.googleapis.com/auth/playintegrity',
      aud: 'https://oauth2.googleapis.com/token',
    });
    const signatureBytes = Uint8Array.from(
      atob(signature!.replace(/-/g, '+').replace(/_/g, '/') + '=='.slice((signature!.length * 3) % 4 ? 0 : 2)),
      (char) => char.charCodeAt(0),
    );
    const valid = await crypto.subtle.verify(
      'RSASSA-PKCS1-v1_5',
      pair.publicKey,
      signatureBytes,
      new TextEncoder().encode(`${header}.${claims}`),
    );
    expect(valid).toBe(true);

    expect(calls[1]!.url).toBe('https://playintegrity.googleapis.com/v1/com.example.app:decodeIntegrityToken');
    expect((calls[1]!.init.headers as Record<string, string>).authorization).toBe('Bearer access-token');
    expect(JSON.parse(calls[1]!.init.body as string)).toEqual({ integrityToken: 'integrity-token' });
  });

  it('surfaces HTTP failures from Google', async () => {
    const fakeFetch = (async () => new Response('denied', { status: 403 })) as unknown as typeof fetch;
    await expect(
      verifyPlayIntegrityToken({
        token: 't',
        serviceAccount: { client_email: 'x', private_key: 'not a key' },
        policy,
        fetch: fakeFetch,
      }),
    ).rejects.toThrow();
  });
});
