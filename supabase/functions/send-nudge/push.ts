// Pure helpers for send-nudge: push text and FCM HTTP v1 auth. No Supabase imports, so they
// can be unit-tested with `deno test` (see push_test.ts).

export type Kind = 'flag' | 'presence';
export type Locale = 'en' | 'es';

const TEXT: Record<Locale, { title: string; fallback: string; presence: string }> = {
  en: { title: 'me4us', fallback: 'Thinking of you.', presence: 'Go be present for a moment.' },
  es: { title: 'me4us', fallback: 'Pensando en vos.', presence: 'Andá a estar presente un momento.' },
};

/**
 * Notification text for the recipient. A presence nudge NEVER carries a reason (CLAUDE.md):
 * whatever text arrives is ignored. No sender name either: names are Me data (owner-only).
 */
export function nudgeNotification(kind: Kind, text: string | null | undefined, locale: string | null | undefined) {
  const t = TEXT[locale === 'es' ? 'es' : 'en'];
  const custom = (text ?? '').trim();
  const body = kind === 'presence' ? t.presence : custom || t.fallback;
  return { title: t.title, body };
}

/** The FCM v1 message for one device token. */
export function fcmMessage(token: string, kind: Kind, text: string | null | undefined, locale: string | null | undefined) {
  return {
    message: {
      token,
      notification: nudgeNotification(kind, text, locale),
      data: { type: 'nudge', kind },
      android: { priority: 'HIGH', notification: { channel_id: 'nudges' } },
    },
  };
}

/** FCM says this token will never work again: remove it from the profile. */
export function isDeadToken(status: number, body: string): boolean {
  return status === 404 || (status === 400 && /UNREGISTERED|INVALID_ARGUMENT.*registration/i.test(body)) ||
    /"errorCode":\s*"UNREGISTERED"/.test(body);
}

export interface ServiceAccount {
  project_id: string;
  client_email: string;
  private_key: string;
  token_uri?: string;
}

function b64url(data: Uint8Array | string): string {
  const bytes = typeof data === 'string' ? new TextEncoder().encode(data) : data;
  let s = '';
  for (const b of bytes) s += String.fromCharCode(b);
  return btoa(s).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
}

/** PEM private key -> DER bytes, as a plain ArrayBuffer (what crypto.subtle.importKey types accept). */
function pemToDer(pem: string): ArrayBuffer {
  const b64 = pem.replace(/-----[^-]+-----/g, '').replace(/\s+/g, '');
  const raw = atob(b64);
  const out = new ArrayBuffer(raw.length);
  const view = new Uint8Array(out);
  for (let i = 0; i < raw.length; i++) view[i] = raw.charCodeAt(i);
  return out;
}

let cached: { token: string; until: number } | null = null;

/** OAuth access token for FCM from the service account (signed JWT grant), cached ~55 min. */
export async function googleAccessToken(sa: ServiceAccount, now = Date.now()): Promise<string> {
  if (cached && cached.until > now) return cached.token;
  const aud = sa.token_uri ?? 'https://oauth2.googleapis.com/token';
  const iat = Math.floor(now / 1000);
  const unsigned = `${b64url(JSON.stringify({ alg: 'RS256', typ: 'JWT' }))}.${
    b64url(JSON.stringify({
      iss: sa.client_email,
      scope: 'https://www.googleapis.com/auth/firebase.messaging',
      aud,
      iat,
      exp: iat + 3600,
    }))
  }`;
  const key = await crypto.subtle.importKey(
    'pkcs8',
    pemToDer(sa.private_key),
    { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' },
    false,
    ['sign'],
  );
  const sig = new Uint8Array(await crypto.subtle.sign('RSASSA-PKCS1-v1_5', key, new TextEncoder().encode(unsigned)));
  const res = await fetch(aud, {
    method: 'POST',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({
      grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer',
      assertion: `${unsigned}.${b64url(sig)}`,
    }),
  });
  if (!res.ok) throw new Error(`Google token request failed: ${res.status} ${await res.text()}`);
  const json = await res.json() as { access_token: string; expires_in: number };
  cached = { token: json.access_token, until: now + (json.expires_in - 300) * 1000 };
  return json.access_token;
}
