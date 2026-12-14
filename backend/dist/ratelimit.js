"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.rateLimit = rateLimit;
exports.resetRateLimits = resetRateLimits;
exports.clientIp = clientIp;
const util_1 = require("./util");
const buckets = new Map();
/** Small in-process limiter: enough for one free instance, resets on restart. */
function rateLimit(key, max, windowMs) {
    const now = Date.now();
    const bucket = buckets.get(key);
    if (!bucket || bucket.resetAt < now) {
        buckets.set(key, { count: 1, resetAt: now + windowMs });
        return;
    }
    bucket.count += 1;
    if (bucket.count > max) {
        const seconds = Math.ceil((bucket.resetAt - now) / 1000);
        throw new util_1.ApiError(429, 'too_many_requests', `Too many attempts. Try again in ${seconds} seconds.`, {
            retry_after_seconds: seconds,
        });
    }
}
/** Test seam: drop every bucket. Never called from request handling. */
function resetRateLimits() {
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
function clientIp(req) {
    const ip = String(req.ip || '').trim();
    if (ip)
        return ip.replace(/^::ffff:/, '');
    return 'unknown';
}
