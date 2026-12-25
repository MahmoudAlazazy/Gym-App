import crypto from 'crypto';
import { env } from './env';
import { q } from './db';
import { enqueue, registerJob } from './jobs';

/// One notification, written by the server when something happens.
///
/// The row is the record the app reads; the push is a best effort on top of it,
/// so a phone with no token, a provider with no key or a failing send never costs
/// the client the notification itself. The app never creates one of these: it
/// only reads them and marks them read.
export interface NotifyInput {
  userId: string;
  kind: string;
  title: string;
  body?: string | null;
  data?: Record<string, unknown>;
}

export async function notify(input: NotifyInput): Promise<{ id: string; pushed: number }> {
  // `pushed` is kept in the answer for callers that log it, but delivery is now
  // the worker's: 0 here means "queued", not "no devices".  
  const row = await q<{ id: string }>(
    `insert into api.notifications (user_id, kind, title, body, data)
     values ($1,$2,$3,$4,$5) returning id`,
    [input.userId, input.kind, input.title, input.body ?? null, input.data ? JSON.stringify(input.data) : null],
  );
  const id = row[0]?.id ?? '';
  // The row is the record and it is already stored, which is all the caller
  // needs. The push goes to the outbox: a slow or failing provider used to hold
  // the request open and lose the send when it failed.
  await enqueue('push', {
    userId: input.userId,
    message: {
      title: input.title,
      body: input.body ?? '',
      data: { kind: input.kind, notification_id: id, ...(input.data ?? {}) },
    },
  });
  return { id, pushed: 0 };
}

/// True when a Firebase service account is configured. Until then every push is
/// skipped and the in-app list is the whole feature.
export function pushConfigured(): boolean {
  return env.fcmServiceAccount.trim().length > 0;
}

interface PushMessage {
  title: string;
  body: string;
  data?: Record<string, string>;
}

let cachedToken: { value: string; expiresAt: number } | null = null;

/// An OAuth access token for FCM HTTP v1, minted from the service account.
///
/// The key never leaves the server: it arrives as one environment variable and is
/// signed here. A wrong or expired key throws, and the caller treats that as a
/// skipped push rather than a failed notification.
async function accessToken(): Promise<string> {
  if (cachedToken && cachedToken.expiresAt > Date.now() + 60_000) return cachedToken.value;
  const raw = env.fcmServiceAccount.trim();
  const account = JSON.parse(raw) as { client_email: string; private_key: string; token_uri?: string };
  const now = Math.floor(Date.now() / 1000);
  const header = Buffer.from(JSON.stringify({ alg: 'RS256', typ: 'JWT' })).toString('base64url');
  const claims = Buffer.from(
    JSON.stringify({
      iss: account.client_email,
      scope: 'https://www.googleapis.com/auth/firebase.messaging',
      aud: account.token_uri ?? 'https://oauth2.googleapis.com/token',
      iat: now,
      exp: now + 3600,
    }),
  ).toString('base64url');
  const signature = crypto
    .createSign('RSA-SHA256')
    .update(`${header}.${claims}`)
    .sign(account.private_key)
    .toString('base64url');
  const assertion = `${header}.${claims}.${signature}`;
  const res = await fetch(account.token_uri ?? 'https://oauth2.googleapis.com/token', {
    method: 'POST',
    headers: { 'content-type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({
      grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer',
      assertion,
    }),
    signal: AbortSignal.timeout(10_000),
  });
  const body: any = await res.json().catch(() => ({}));
  if (!res.ok || !body?.access_token) {
    throw new Error(body?.error_description || body?.error || `token HTTP ${res.status}`);
  }
  const ttl = Number(body.expires_in ?? 3600);
  cachedToken = { value: String(body.access_token), expiresAt: Date.now() + ttl * 1000 };
  return cachedToken.value;
}

/// Sends one push to every device this account registered.
///
/// Answers how many devices accepted it. With no service account, or no device,
/// it answers 0 and nothing else happens: the notification row is already written.
export async function pushToUser(userId: string, message: PushMessage): Promise<number> {
  if (!pushConfigured()) return 0;
  const tokens = await q<{ token: string }>(`select token from api.push_tokens where user_id = $1`, [userId]);
  if (tokens.length === 0) return 0;
  let token: string;
  try {
    token = await accessToken();
  } catch (err: any) {
    console.error('[push] no access token:', err?.message || err);
    return 0;
  }
  let sent = 0;
  for (const device of tokens) {
    try {
      const res = await fetch(`https://fcm.googleapis.com/v1/projects/${env.fcmProjectId}/messages:send`, {
        method: 'POST',
        headers: { authorization: `Bearer ${token}`, 'content-type': 'application/json' },
        body: JSON.stringify({
          message: {
            token: device.token,
            notification: { title: message.title, body: message.body },
            data: message.data ?? {},
          },
        }),
        signal: AbortSignal.timeout(10_000),
      });
      if (res.ok) {
        sent += 1;
        continue;
      }
      const body: any = await res.json().catch(() => ({}));
      const reason = body?.error?.status ?? `HTTP ${res.status}`;
      // A token Firebase no longer knows is dead weight: drop it, so the next
      // notification does not keep paying for it.
      if (reason === 'NOT_FOUND' || reason === 'INVALID_ARGUMENT') {
        await q(`delete from api.push_tokens where token = $1`, [device.token]);
      } else {
        console.error('[push] rejected:', reason);
      }
    } catch (err: any) {
      console.error('[push] send failed:', err?.message || err);
    }
  }
  return sent;
}

// The worker's side of a queued push.
registerJob('push', async (payload: any) => {
  await pushToUser(payload.userId, payload.message);
});
