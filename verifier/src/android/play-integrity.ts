import { equalBytes, utf8 } from '../encoding.js';
import { type ServiceAccountKey, fetchAccessToken } from './google-auth.js';

/** Subset of `tokenPayloadExternal` from `decodeIntegrityToken` that this verifier reads. */
export interface IntegrityPayload {
  requestDetails?: { requestPackageName?: string; requestHash?: string; timestampMillis?: string };
  appIntegrity?: {
    appRecognitionVerdict?: string;
    packageName?: string;
    certificateSha256Digest?: string[];
    versionCode?: string;
  };
  deviceIntegrity?: { deviceRecognitionVerdict?: string[] };
  accountDetails?: { appLicensingVerdict?: string };
  [field: string]: unknown;
}

export type DeviceIntegrityLevel = 'strong' | 'device' | 'basic' | 'none';

export type PlayIntegrityFailure =
  | 'requestHash'
  | 'packageName'
  | 'stale'
  | 'appNotRecognized'
  | 'certificate'
  | 'deviceIntegrity'
  | 'unlicensed';

export interface PlayIntegrityVerdict {
  ok: boolean;
  failures: PlayIntegrityFailure[];
  deviceIntegrity: DeviceIntegrityLevel;
  appRecognitionVerdict: string;
  appLicensingVerdict: string;
  payload: IntegrityPayload;
}

export interface PlayIntegrityPolicy {
  packageName: string;
  /** `androidRequestHash(challenge, requestData)` recomputed from the request received. */
  requestHash: string;
  /** Maximum token age. Defaults to 2 minutes. */
  maxAgeMs?: number;
  /** Lowest acceptable device level. Defaults to `device` (MEETS_DEVICE_INTEGRITY). */
  minimumDeviceIntegrity?: Exclude<DeviceIntegrityLevel, 'none'>;
  /** Require `LICENSED`. Defaults to true; sideloaded builds are `UNLICENSED`. */
  requireLicensed?: boolean;
  /** Optional allow-list of signing certificate SHA-256 digests (base64url, as Google returns them). */
  certificateSha256Digests?: string[];
  now?: number;
}

const CLOCK_SKEW_MS = 60_000;
const LEVELS: DeviceIntegrityLevel[] = ['none', 'basic', 'device', 'strong'];

/** Calls Google's `decodeIntegrityToken` and evaluates the verdict against `policy`. */
export async function verifyPlayIntegrityToken(options: {
  token: string;
  serviceAccount: ServiceAccountKey;
  policy: PlayIntegrityPolicy;
  fetch?: typeof fetch;
}): Promise<PlayIntegrityVerdict> {
  const accessToken = await fetchAccessToken(options.serviceAccount, { fetch: options.fetch });
  const payload = await decodeIntegrityToken({
    packageName: options.policy.packageName,
    token: options.token,
    accessToken,
    fetch: options.fetch,
  });
  return evaluatePlayIntegrity(payload, options.policy);
}

export async function decodeIntegrityToken(options: {
  packageName: string;
  token: string;
  accessToken: string;
  fetch?: typeof fetch;
}): Promise<IntegrityPayload> {
  const url = `https://playintegrity.googleapis.com/v1/${encodeURIComponent(options.packageName)}:decodeIntegrityToken`;
  const response = await (options.fetch ?? fetch)(url, {
    method: 'POST',
    headers: {
      authorization: `Bearer ${options.accessToken}`,
      'content-type': 'application/json',
    },
    body: JSON.stringify({ integrityToken: options.token }),
  });
  if (!response.ok) throw new Error(`decodeIntegrityToken failed with HTTP ${response.status}`);
  const body = (await response.json()) as { tokenPayloadExternal?: IntegrityPayload };
  if (!body.tokenPayloadExternal) throw new Error('decodeIntegrityToken returned no payload');
  return body.tokenPayloadExternal;
}

/** Pure policy evaluation of a decoded payload; never throws. */
export function evaluatePlayIntegrity(
  payload: IntegrityPayload,
  policy: PlayIntegrityPolicy,
): PlayIntegrityVerdict {
  const failures: PlayIntegrityFailure[] = [];
  const request = payload.requestDetails ?? {};
  const app = payload.appIntegrity ?? {};

  if (!request.requestHash || !equalBytes(utf8(request.requestHash), utf8(policy.requestHash))) {
    failures.push('requestHash');
  }
  if (request.requestPackageName !== policy.packageName) failures.push('packageName');

  const timestamp = Number(request.timestampMillis);
  const age = (policy.now ?? Date.now()) - timestamp;
  if (!Number.isFinite(timestamp) || age > (policy.maxAgeMs ?? 120_000) || age < -CLOCK_SKEW_MS) {
    failures.push('stale');
  }

  const appRecognitionVerdict = app.appRecognitionVerdict ?? 'UNEVALUATED';
  if (appRecognitionVerdict !== 'PLAY_RECOGNIZED') failures.push('appNotRecognized');
  else if (app.packageName !== undefined && app.packageName !== policy.packageName) failures.push('packageName');

  const allowedDigests = policy.certificateSha256Digests;
  if (allowedDigests?.length && !(app.certificateSha256Digest ?? []).some((digest) => allowedDigests.includes(digest))) {
    failures.push('certificate');
  }

  const deviceIntegrity = deviceLevel(payload.deviceIntegrity?.deviceRecognitionVerdict ?? []);
  if (LEVELS.indexOf(deviceIntegrity) < LEVELS.indexOf(policy.minimumDeviceIntegrity ?? 'device')) {
    failures.push('deviceIntegrity');
  }

  const appLicensingVerdict = payload.accountDetails?.appLicensingVerdict ?? 'UNEVALUATED';
  if ((policy.requireLicensed ?? true) && appLicensingVerdict !== 'LICENSED') failures.push('unlicensed');

  return {
    ok: failures.length === 0,
    failures: [...new Set(failures)],
    deviceIntegrity,
    appRecognitionVerdict,
    appLicensingVerdict,
    payload,
  };
}

function deviceLevel(labels: string[]): DeviceIntegrityLevel {
  if (labels.includes('MEETS_STRONG_INTEGRITY')) return 'strong';
  if (labels.includes('MEETS_DEVICE_INTEGRITY')) return 'device';
  if (labels.includes('MEETS_BASIC_INTEGRITY')) return 'basic';
  return 'none';
}
