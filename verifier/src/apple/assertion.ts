import { decodeCbor } from '../cbor.js';
import { base64ToBytes, equalBytes, sha256 } from '../encoding.js';
import { derToRawSignature } from '../x509.js';
import { type AuthenticatorData, appIdHash, parseAuthenticatorData } from './authenticator-data.js';

export type AssertionFailure = 'format' | 'signature' | 'rpId' | 'counter';

export type AssertionVerdict =
  | { ok: true; counter: number }
  | { ok: false; failure: AssertionFailure; detail?: string };

export interface AssertionInput {
  /** `AttestationResult.token` when `isFirstAttestation` is false (base64 CBOR). */
  assertion: string;
  /** SHA-256(challenge || requestData) for this request, see `bindingHash`. */
  clientDataHash: Uint8Array;
  /** Public key stored from the verified attestation. */
  publicKey: Uint8Array;
  /** Counter stored from the last accepted assertion, 0 right after attestation. */
  previousCounter: number;
  teamId: string;
  bundleId: string;
}

/**
 * Verifies an App Attest assertion. On success, persist `counter` for this
 * key atomically (compare-and-set against `previousCounter`), so two
 * concurrent requests can never both pass with the same counter.
 */
export async function verifyAssertion(input: AssertionInput): Promise<AssertionVerdict> {
  let signature: Uint8Array<ArrayBuffer>;
  let authenticatorData: Uint8Array<ArrayBuffer>;
  try {
    const decoded = decodeCbor(base64ToBytes(input.assertion));
    if (!(decoded instanceof Map)) throw new Error('assertion is not a map');
    const sig = decoded.get('signature');
    const auth = decoded.get('authenticatorData');
    if (!(sig instanceof Uint8Array) || !(auth instanceof Uint8Array)) throw new Error('missing fields');
    signature = sig;
    authenticatorData = auth;
  } catch (error) {
    return { ok: false, failure: 'format', detail: error instanceof Error ? error.message : undefined };
  }

  const nonce = await sha256(authenticatorData, input.clientDataHash);
  let valid = false;
  try {
    const key = await crypto.subtle.importKey(
      'raw',
      new Uint8Array(input.publicKey),
      { name: 'ECDSA', namedCurve: 'P-256' },
      false,
      ['verify'],
    );
    valid = await crypto.subtle.verify(
      { name: 'ECDSA', hash: 'SHA-256' },
      key,
      derToRawSignature(signature, 32),
      nonce,
    );
  } catch {
    valid = false;
  }
  if (!valid) return { ok: false, failure: 'signature' };

  let auth: AuthenticatorData;
  try {
    auth = parseAuthenticatorData(authenticatorData, { hasCredentialData: false });
  } catch (error) {
    return { ok: false, failure: 'format', detail: error instanceof Error ? error.message : undefined };
  }
  if (!equalBytes(auth.rpIdHash, await appIdHash(input.teamId, input.bundleId))) {
    return { ok: false, failure: 'rpId' };
  }
  if (!isCounterFresh(auth.counter, input.previousCounter)) return { ok: false, failure: 'counter' };
  return { ok: true, counter: auth.counter };
}

/** Assertion counters must strictly increase; equal or lower means replay or a cloned key. */
export function isCounterFresh(counter: number, previousCounter: number): boolean {
  return counter > previousCounter;
}
