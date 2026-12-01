import { type DerNode, DerError, Tag, derChildren, parseDer } from '../asn1.js';
import { type CborValue, decodeCbor } from '../cbor.js';
import { type Bytes, base64ToBytes, concat, equalBytes, pemToDer, sha256, utf8 } from '../encoding.js';
import { type Certificate, parseCertificate, verifyChain } from '../x509.js';
import { appIdHash, parseAuthenticatorData } from './authenticator-data.js';
import { APPLE_APP_ATTESTATION_ROOT_CA } from './root-ca.js';

export type AppAttestEnvironment = 'development' | 'production';

export type AttestationFailure =
  | 'format'
  | 'certificateChain'
  | 'nonce'
  | 'keyId'
  | 'rpId'
  | 'counter'
  | 'aaguid'
  | 'credentialId';

export interface VerifiedAttestation {
  keyId: Bytes;
  /** X9.62 uncompressed P-256 public key; store it to verify assertions. */
  publicKey: Bytes;
  receipt: Bytes;
  environment: AppAttestEnvironment;
  validationCategory?: number;
  bundleVersion?: string;
}

export type AttestationVerdict =
  | { ok: true; attestation: VerifiedAttestation }
  | { ok: false; failure: AttestationFailure; detail?: string };

export interface AttestationInput {
  /** `AttestationResult.token` when `isFirstAttestation` is true (base64 CBOR). */
  attestation: string;
  /** `AttestationResult.keyId` (base64). */
  keyId: string;
  /** SHA-256(challenge || requestData), see `bindingHash`. */
  clientDataHash: Uint8Array;
  teamId: string;
  bundleId: string;
  now?: Date;
}

const NONCE_EXTENSION = '1.2.840.113635.100.8.2';

const AAGUIDS: Array<[Bytes, AppAttestEnvironment]> = [
  [concat(utf8('appattest'), new Uint8Array(7)), 'production'],
  // Apple's server validation guide documents "appattestdevelop" while
  // "Preparing to use the App Attest service" documents "appattestsandbox"
  // for the same sandbox environment, so both are accepted as development.
  [utf8('appattestdevelop'), 'development'],
  [utf8('appattestsandbox'), 'development'],
];

class Failure extends Error {
  constructor(readonly failure: AttestationFailure, detail?: string) {
    super(detail);
  }
}

let pinnedRoot: Certificate | undefined;

/** Verifies a first-time App Attest attestation object, following Apple's server steps. */
export async function verifyAttestation(input: AttestationInput): Promise<AttestationVerdict> {
  try {
    return { ok: true, attestation: await verify(input) };
  } catch (error) {
    if (error instanceof Failure) return { ok: false, failure: error.failure, detail: error.message || undefined };
    return { ok: false, failure: 'format', detail: error instanceof Error ? error.message : String(error) };
  }
}

async function verify(input: AttestationInput): Promise<VerifiedAttestation> {
  const decoded = decodeCbor(base64ToBytes(input.attestation));
  const fmt = field(decoded, 'fmt');
  const statement = field(decoded, 'attStmt');
  const authData = field(decoded, 'authData');
  const x5c = field(statement, 'x5c');
  const receipt = field(statement, 'receipt');
  if (fmt !== 'apple-appattest' || !(authData instanceof Uint8Array) || !(receipt instanceof Uint8Array)) {
    throw new Failure('format', 'not an apple-appattest object');
  }
  if (!Array.isArray(x5c) || x5c.length < 2 || !x5c.every((cert) => cert instanceof Uint8Array)) {
    throw new Failure('format', 'x5c must hold the leaf and intermediate certificates');
  }

  const chain = (x5c as Bytes[]).map(parseCertificate);
  pinnedRoot ??= parseCertificate(pemToDer(APPLE_APP_ATTESTATION_ROOT_CA));
  try {
    await verifyChain(chain, pinnedRoot, input.now ?? new Date());
  } catch (error) {
    throw new Failure('certificateChain', error instanceof Error ? error.message : undefined);
  }
  const leaf = chain[0]!;

  const nonce = await sha256(authData, input.clientDataHash);
  const extension = leaf.extensions.get(NONCE_EXTENSION);
  if (!extension || !equalBytes(nonceFromExtension(extension), nonce)) throw new Failure('nonce');

  const keyId = base64ToBytes(input.keyId);
  if (!equalBytes(await sha256(leaf.publicKey), keyId)) throw new Failure('keyId');

  const auth = parseAuthenticatorData(authData, { hasCredentialData: true });
  if (!equalBytes(auth.rpIdHash, await appIdHash(input.teamId, input.bundleId))) throw new Failure('rpId');
  if (auth.counter !== 0) throw new Failure('counter');
  const environment = AAGUIDS.find(([aaguid]) => auth.aaguid && equalBytes(auth.aaguid, aaguid))?.[1];
  if (!environment) throw new Failure('aaguid');
  if (!auth.credentialId || !equalBytes(auth.credentialId, keyId)) throw new Failure('credentialId');

  const category = auth.extensions?.get('apple_validation_category_01');
  const bundleVersion = auth.extensions?.get('apple_bundle_version_01');
  return {
    keyId,
    publicKey: leaf.publicKey,
    receipt,
    environment,
    validationCategory: categoryValue(category),
    bundleVersion: typeof bundleVersion === 'string' ? bundleVersion : undefined,
  };
}

/** The extension is SEQUENCE { [1] { OCTET STRING nonce } }; take the single octet string. */
function nonceFromExtension(extension: Bytes): Bytes {
  let node: DerNode = parseDer(extension);
  while (node.tag !== Tag.octetString) {
    const next = derChildren(node)[0];
    if (!next) throw new DerError('nonce not found');
    node = next;
  }
  return node.content;
}

function categoryValue(value: CborValue | undefined): number | undefined {
  if (typeof value === 'number') return value;
  if (value instanceof Uint8Array && value.length === 4) {
    return new DataView(value.buffer, value.byteOffset, 4).getUint32(0, true);
  }
  return undefined;
}

function field(value: CborValue, key: string): CborValue {
  if (!(value instanceof Map)) throw new Failure('format', `expected a map holding ${key}`);
  return value.get(key);
}
