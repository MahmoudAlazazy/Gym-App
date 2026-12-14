"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.rateLimit = rateLimit;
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
function clientIp(req) {
    const forwarded = String(req.headers['x-forwarded-for'] || '').split(',')[0].trim();
    return forwarded || req.ip || 'unknown';
}
