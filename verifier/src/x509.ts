import { type DerNode, DerError, Tag, child, derChildren, oidToString, parseDer } from './asn1.js';
import { type Bytes, equalBytes } from './encoding.js';

export interface Certificate {
  tbs: Bytes;
  signatureHash: 'SHA-256' | 'SHA-384';
  signature: Bytes;
  issuer: Bytes;
  subject: Bytes;
  notBefore: Date;
  notAfter: Date;
  spki: Bytes;
  curve: 'P-256' | 'P-384';
  /** X9.62 uncompressed point from the subject public key. */
  publicKey: Bytes;
  isCa: boolean;
  extensions: Map<string, Bytes>;
}

const SIGNATURE_HASHES: Record<string, Certificate['signatureHash']> = {
  '1.2.840.10045.4.3.2': 'SHA-256',
  '1.2.840.10045.4.3.3': 'SHA-384',
};

const CURVES: Record<string, Certificate['curve']> = {
  '1.2.840.10045.3.1.7': 'P-256',
  '1.3.132.0.34': 'P-384',
};

const EC_PUBLIC_KEY = '1.2.840.10045.2.1';
const BASIC_CONSTRAINTS = '2.5.29.19';

export function parseCertificate(der: Bytes): Certificate {
  const cert = parseDer(der);
  if (cert.end !== der.length || cert.tag !== Tag.sequence) throw new DerError('not a certificate');
  const [tbs, algorithm, signature] = derChildren(cert);
  if (!tbs || !algorithm || !signature) throw new DerError('incomplete certificate');

  const fields = derChildren(tbs);
  const shift = fields[0]?.tag === 0xa0 ? 1 : 0;
  const field = (index: number) => {
    const node = fields[index + shift];
    if (!node) throw new DerError(`missing tbs field ${index}`);
    return node;
  };
  const validity = field(3);
  const spki = field(5);

  const signatureHash = SIGNATURE_HASHES[oidToString(child(algorithm, 0).content)];
  if (!signatureHash) throw new DerError('unsupported signature algorithm');
  const keyAlgorithm = child(spki, 0);
  if (oidToString(child(keyAlgorithm, 0).content) !== EC_PUBLIC_KEY) throw new DerError('not an EC key');
  const curve = CURVES[oidToString(child(keyAlgorithm, 1).content)];
  if (!curve) throw new DerError('unsupported curve');

  const extensions = new Map<string, Bytes>();
  const extensionsNode = fields.slice(6 + shift).find((node) => node.tag === 0xa3);
  if (extensionsNode) {
    for (const extension of derChildren(child(extensionsNode, 0))) {
      const parts = derChildren(extension);
      const value = parts[parts.length - 1]!;
      extensions.set(oidToString(parts[0]!.content), value.content);
    }
  }

  return {
    tbs: tbs.raw,
    signatureHash,
    signature: bitStringBytes(signature),
    issuer: field(2).raw,
    subject: field(4).raw,
    notBefore: parseTime(child(validity, 0)),
    notAfter: parseTime(child(validity, 1)),
    spki: spki.raw,
    curve,
    publicKey: bitStringBytes(child(spki, 1)),
    isCa: isCa(extensions.get(BASIC_CONSTRAINTS)),
    extensions,
  };
}

/** Validates `chain` (leaf first) up to the pinned `root` at `now`. Throws on any failure. */
export async function verifyChain(chain: Certificate[], root: Certificate, now: Date): Promise<void> {
  const path = [...chain, root];
  for (let i = 0; i < path.length; i++) {
    const cert = path[i]!;
    if (now < cert.notBefore || now > cert.notAfter) throw new Error(`certificate ${i} is not valid at ${now.toISOString()}`);
    if (i > 0 && !cert.isCa) throw new Error(`certificate ${i} is not a CA`);
    const issuer = path[Math.min(i + 1, path.length - 1)]!;
    if (!equalBytes(cert.issuer, issuer.subject)) throw new Error(`certificate ${i} issuer mismatch`);
    if (!(await verifySignedBy(cert, issuer))) throw new Error(`certificate ${i} has an invalid signature`);
  }
}

export async function verifySignedBy(cert: Certificate, issuer: Certificate): Promise<boolean> {
  const key = await crypto.subtle.importKey(
    'spki',
    issuer.spki,
    { name: 'ECDSA', namedCurve: issuer.curve },
    false,
    ['verify'],
  );
  return crypto.subtle.verify(
    { name: 'ECDSA', hash: cert.signatureHash },
    key,
    derToRawSignature(cert.signature, issuer.curve === 'P-256' ? 32 : 48),
    cert.tbs,
  );
}

/** Web Crypto expects ECDSA signatures as r || s, X.509 and App Attest use DER. */
export function derToRawSignature(der: Bytes, size: number): Bytes {
  const sequence = parseDer(der);
  const raw = new Uint8Array(size * 2);
  derChildren(sequence).forEach((integer, index) => {
    let value = integer.content;
    while (value.length > size && value[0] === 0) value = value.subarray(1);
    if (value.length > size) throw new DerError('integer too long');
    raw.set(value, size * (index + 1) - value.length);
  });
  return raw;
}

function bitStringBytes(node: DerNode): Bytes {
  if (node.tag !== Tag.bitString || node.content[0] !== 0) throw new DerError('unexpected bit string');
  return node.content.slice(1);
}

function isCa(basicConstraints: Bytes | undefined): boolean {
  if (!basicConstraints) return false;
  const first = derChildren(parseDer(basicConstraints))[0];
  return first?.tag === Tag.boolean && first.content[0] !== 0;
}

function parseTime(node: DerNode): Date {
  const text = new TextDecoder().decode(node.content);
  const match =
    node.tag === Tag.utcTime
      ? /^(\d{2})(\d{2})(\d{2})(\d{2})(\d{2})(\d{2})Z$/.exec(text)
      : /^(\d{4})(\d{2})(\d{2})(\d{2})(\d{2})(\d{2})Z$/.exec(text);
  if (!match) throw new DerError(`unsupported time ${text}`);
  const [, y, mo, d, h, mi, s] = match.map(Number) as number[];
  const year = node.tag === Tag.utcTime ? (y! < 50 ? 2000 + y! : 1900 + y!) : y!;
  return new Date(Date.UTC(year, mo! - 1, d!, h!, mi!, s!));
}
