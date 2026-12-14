import { ApiError } from './util';

const buckets = new Map<string, { count: number; resetAt: number }>();

/** Small in-process limiter: enough for one free instance, resets on restart. */
export function rateLimit(key: string, max: number, windowMs: number): void {
  const now = Date.now();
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

export function clientIp(req: { ip?: string; headers: Record<string, any> }): string {
  const forwarded = String(req.headers['x-forwarded-for'] || '').split(',')[0].trim();
  return forwarded || req.ip || 'unknown';
}
