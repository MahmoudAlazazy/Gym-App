import { ApiError } from './util';

const buckets = new Map<string, { count: number; resetAt: number }>();
/** Above this many keys the expired ones are swept, so the map cannot grow forever. */
const SWEEP_AT = 5000;

function sweep(now: number): void {
  for (const [key, bucket] of buckets) {
    if (bucket.resetAt < now) buckets.delete(key);
  }
}

/**
 * The shared counter.
 *
 * One statement: insert the first hit, or bump the count if the window is still
 * open, or start it again if it is not. `on conflict do update` with the
 * `case` inside is one atomic write, so two instances racing on the same key
 * cannot both read 4 and write 5. Returns null when the database cannot answer,
 * which is the caller's signal to fall back rather than to allow.
 */
async function sharedHit(key: string, max: number, windowMs: number): Promise<{ allowed: boolean; retrySeconds: number } | null> {
  try {
    // Imported here, not at the top: this module is pulled in by the test
    // harness before its environment is set, and a top-level import of the pool
    // would read the configuration before the test writes it.
    const { q } = await import('./db');
    const rows = await q<{ count: number; reset_at: string }>(
      `insert into api.rate_limits (key, count, reset_at)
       values ($1, 1, now() + ($2 || ' milliseconds')::interval)
       on conflict (key) do update set
         count = case when api.rate_limits.reset_at <= now() then 1 else api.rate_limits.count + 1 end,
         reset_at = case when api.rate_limits.reset_at <= now()
                         then now() + ($2 || ' milliseconds')::interval
                         else api.rate_limits.reset_at end
       returning count, reset_at`,
      [key, String(Math.max(1, Math.round(windowMs)))],
    );
    const row = rows[0];
    if (!row) return null;
    const retrySeconds = Math.max(1, Math.ceil((new Date(row.reset_at).getTime() - Date.now()) / 1000));
    return { allowed: Number(row.count) <= max, retrySeconds };
  } catch (error: any) {
    // A limiter that fails closed on a database hiccup would take the API down
    // with the database. It falls back to the in-process bucket below, which is
    // weaker across instances but never unlimited.
    console.error('[ratelimit] shared counter unavailable', error?.message || error);
    return null;
  }
}

/** One row per key; the sweep keeps the table from growing for ever. */
export async function sweepRateLimits(): Promise<number> {
  const { q } = await import('./db');
  const rows = await q<{ key: string }>(
    `delete from api.rate_limits where reset_at < now() - interval '1 hour' returning key`,
  );
  return rows.length;
}

/** The in-process bucket: the fallback, and the local development default. */
function localLimit(key: string, max: number, windowMs: number): void {
  const now = Date.now();
  if (buckets.size >= SWEEP_AT) sweep(now);
  const bucket = buckets.get(key);
  if (!bucket || bucket.resetAt < now) {
    buckets.set(key, { count: 1, resetAt: now + windowMs });
    return;
  }
  bucket.count += 1;
  if (bucket.count > max) {
    const seconds = Math.ceil((bucket.resetAt - now) / 1000);
    throw new ApiError(429, 'too_many_requests', `Too many attempts. Try again in ${seconds} seconds.`, {
      retry_after_seconds: seconds,
    });
  }
}

/**
 * The limit a route asks for.
 *
 * `key` names the policy and the subject ("login:1.2.3.4", "upload:<userId>"),
 * so each surface has its own budget and each subject its own count. The shared
 * counter answers first; the in-process bucket answers when it cannot.
 */
export async function rateLimit(key: string, max: number, windowMs: number): Promise<void> {
  const shared = await sharedHit(key, max, windowMs);
  if (shared) {
    if (shared.allowed) return;
    throw new ApiError(429, 'too_many_requests', `Too many attempts. Try again in ${shared.retrySeconds} seconds.`, {
      retry_after_seconds: shared.retrySeconds,
    });
  }
  localLimit(key, max, windowMs);
}

/** Test seam: drop every bucket. Never called from request handling. */
export function resetRateLimits(): void {
  buckets.clear();
}

/**
 * The caller's address.
 *
 * `req.ip` is the only trustworthy source: Express derives it from the socket
 * plus the number of trusted proxy hops configured in app.ts. The
 * X-Forwarded-For header on its own is whatever the caller typed, so reading it
 * here would let one client pretend to be a new address on every request and
 * walk straight through every limiter keyed on it.
 */
export function clientIp(req: { ip?: string; headers: Record<string, any> }): string {
  const ip = String(req.ip || '').trim();
  if (ip) return ip.replace(/^::ffff:/, '');
  return 'unknown';
}
