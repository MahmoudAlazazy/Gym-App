import { ApiError } from './util';

const buckets = new Map<string, { count: number; resetAt: number }>();
/** Above this many keys the expired ones are swept, so the map cannot grow forever. */
const SWEEP_AT = 5000;

function sweep(now: number): void {
  for (const [key, bucket] of buckets) {
    if (bucket.resetAt < now) buckets.delete(key);
  }
}

/** Small in-process limiter: enough for one free instance, resets on restart. */
export function rateLimit(key: string, max: number, windowMs: number): void {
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
