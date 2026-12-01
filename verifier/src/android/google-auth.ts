import { bytesToBase64Url, pemToDer, utf8 } from '../encoding.js';

/** Fields of a Google Cloud service-account JSON key that are needed here. */
export interface ServiceAccountKey {
  client_email: string;
  private_key: string;
  token_uri?: string;
}

export const PLAY_INTEGRITY_SCOPE = 'https://www.googleapis.com/auth/playintegrity';
const DEFAULT_TOKEN_URI = 'https://oauth2.googleapis.com/token';

/** Signs a service-account JWT (RS256) and exchanges it for an OAuth access token. */
export async function fetchAccessToken(
  account: ServiceAccountKey,
  options: { fetch?: typeof fetch; now?: number; scope?: string } = {},
): Promise<string> {
  const tokenUri = account.token_uri ?? DEFAULT_TOKEN_URI;
  const assertion = await signServiceAccountJwt(account, {
    audience: tokenUri,
    scope: options.scope ?? PLAY_INTEGRITY_SCOPE,
    now: options.now ?? Date.now(),
  });
  const response = await (options.fetch ?? fetch)(tokenUri, {
    method: 'POST',
    headers: { 'content-type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({
      grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer',
      assertion,
    }).toString(),
  });
  if (!response.ok) throw new Error(`OAuth token exchange failed with HTTP ${response.status}`);
  const body = (await response.json()) as { access_token?: unknown };
  if (typeof body.access_token !== 'string') throw new Error('OAuth response has no access_token');
  return body.access_token;
}

export async function signServiceAccountJwt(
  account: ServiceAccountKey,
  claims: { audience: string; scope: string; now: number },
): Promise<string> {
  const issuedAt = Math.floor(claims.now / 1000);
  const encode = (value: object) => bytesToBase64Url(utf8(JSON.stringify(value)));
  const unsigned = `${encode({ alg: 'RS256', typ: 'JWT' })}.${encode({
    iss: account.client_email,
    scope: claims.scope,
    aud: claims.audience,
    iat: issuedAt,
    exp: issuedAt + 3600,
  })}`;
  const key = await crypto.subtle.importKey(
    'pkcs8',
    pemToDer(account.private_key),
    { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' },
    false,
    ['sign'],
  );
  const signature = await crypto.subtle.sign('RSASSA-PKCS1-v1_5', key, utf8(unsigned));
  return `${unsigned}.${bytesToBase64Url(new Uint8Array(signature))}`;
}
