import { describe, expect, it } from 'vitest';
import { bytesToBase64Url } from '../src/encoding.js';
import { androidRequestHash, bindingHash } from '../src/request-hash.js';

// Same vectors as android/src/test/.../RequestHashTest.kt, so the plugin and the
// backend agree on SHA-256(challenge || requestData) and its base64url form.
const challenge = new Uint8Array(32).map((_, index) => index);
const hello = new TextEncoder().encode('hello');

describe('request hash', () => {
  it('hashes the challenge alone', async () => {
    expect(await androidRequestHash(challenge)).toBe('Yw3NKWbEM2aRElRIu7JbT_QSpJxzLbLIq8G4WBvXEN0');
  });

  it('hashes the challenge followed by request data', async () => {
    expect(await androidRequestHash(challenge, hello)).toBe('4wHDczMFy5ghAKjERGdSTUTokuT-L1kpbjjHi9-UC0c');
  });

  it('treats empty request data like none', async () => {
    expect(await androidRequestHash(challenge, new Uint8Array(0))).toBe(await androidRequestHash(challenge));
  });

  it('uses the same digest as the iOS clientDataHash', async () => {
    const digest = await bindingHash(challenge, hello);
    expect(digest).toHaveLength(32);
    expect(bytesToBase64Url(digest)).toBe(await androidRequestHash(challenge, hello));
  });

  it('is 43 characters with no padding, well under the 500-byte limit', async () => {
    const hash = await androidRequestHash(challenge, hello);
    expect(hash).toHaveLength(43);
    expect(hash).toMatch(/^[A-Za-z0-9_-]+$/);
  });
});
