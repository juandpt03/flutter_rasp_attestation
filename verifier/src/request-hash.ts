import { type Bytes, bytesToBase64Url, sha256 } from './encoding.js';

/**
 * Binding computed by the plugin on both platforms:
 * SHA-256(challenge || requestData). iOS uses it as `clientDataHash`.
 */
export function bindingHash(challenge: Uint8Array, requestData?: Uint8Array): Promise<Bytes> {
  return sha256(challenge, requestData ?? new Uint8Array(0));
}

/** Android sends the binding as Play Integrity `requestHash`: base64url, no padding. */
export async function androidRequestHash(
  challenge: Uint8Array,
  requestData?: Uint8Array,
): Promise<string> {
  return bytesToBase64Url(await bindingHash(challenge, requestData));
}
