import { type CborValue, decodeCborItem } from '../cbor.js';
import { type Bytes, sha256, utf8 } from '../encoding.js';

export interface AuthenticatorData {
  rpIdHash: Bytes;
  flags: number;
  counter: number;
  /** Present only in attestations (attested credential data flag). */
  aaguid?: Bytes;
  credentialId?: Bytes;
  extensions?: Map<CborValue, CborValue>;
}

const ATTESTED_CREDENTIAL_DATA = 0x40;

/**
 * WebAuthn authenticator data layout used by App Attest. Only attestations
 * carry attested credential data: real assertions also set the AT flag but
 * go straight to the extensions map, so the caller says which one it has.
 */
export function parseAuthenticatorData(
  data: Bytes,
  { hasCredentialData }: { hasCredentialData: boolean },
): AuthenticatorData {
  if (data.length < 37) throw new Error('authenticator data too short');
  const view = new DataView(data.buffer, data.byteOffset, data.byteLength);
  const flags = data[32]!;
  const parsed: AuthenticatorData = {
    rpIdHash: data.slice(0, 32),
    flags,
    counter: view.getUint32(33),
  };
  let offset = 37;
  if (hasCredentialData) {
    if (!(flags & ATTESTED_CREDENTIAL_DATA)) throw new Error('missing attested credential data');
    if (data.length < offset + 18) throw new Error('attested credential data too short');
    parsed.aaguid = data.slice(offset, offset + 16);
    const idLength = view.getUint16(offset + 16);
    offset += 18;
    parsed.credentialId = data.slice(offset, offset + idLength);
    offset += idLength;
    offset = decodeCborItem(data, offset).end;
  }
  // App Attest appends the extensions map without always setting the ED flag.
  if (offset < data.length) {
    const { value } = decodeCborItem(data, offset);
    if (value instanceof Map) parsed.extensions = value;
  }
  return parsed;
}

/** RP ID hash: SHA-256 of the App ID, "<teamId>.<bundleId>". */
export function appIdHash(teamId: string, bundleId: string): Promise<Bytes> {
  return sha256(utf8(`${teamId}.${bundleId}`));
}
