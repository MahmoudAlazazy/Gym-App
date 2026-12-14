"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.securityHeaders = securityHeaders;
exports.docsCsp = docsCsp;
exports.fileCsp = fileCsp;
exports.corsOrigins = corsOrigins;
exports.corsOriginCheck = corsOriginCheck;
const env_1 = require("./env");
/**
 * Response headers every answer carries.
 *
 * Set here rather than through a dependency so the set is visible in one place
 * and cannot drift between routes. The file endpoints add their own
 * `Content-Disposition` and a locked-down CSP on top of these.
 */
function securityHeaders(req, res, next) {
    res.setHeader('X-Content-Type-Options', 'nosniff');
    res.setHeader('X-Frame-Options', 'DENY');
    res.setHeader('Referrer-Policy', 'no-referrer');
    res.setHeader('Permissions-Policy', 'geolocation=(), microphone=(), camera=()');
    res.setHeader('Cross-Origin-Opener-Policy', 'same-origin');
    res.setHeader('Cross-Origin-Resource-Policy', 'same-site');
    if (env_1.isProd) {
        // The API is only reachable over TLS on Render, so the browser may as well
        // be told never to try plain HTTP again.
        res.setHeader('Strict-Transport-Security', 'max-age=31536000; includeSubDomains');
    }
    next();
}
/** The Swagger page loads its CSS and JS from a CDN and runs one inline script. */
function docsCsp() {
    return [
        "default-src 'self'",
        "script-src 'self' 'unsafe-inline' https://cdn.jsdelivr.net",
        "style-src 'self' 'unsafe-inline' https://cdn.jsdelivr.net",
        "img-src 'self' data: https://cdn.jsdelivr.net",
        "connect-src 'self'",
        "frame-ancestors 'none'",
        "base-uri 'none'",
    ].join('; ');
}
/** An uploaded file is never a document: it may not load anything or run anything. */
function fileCsp() {
    return "default-src 'none'; sandbox";
}
/**
 * The list of origins the browser may call this API from.
 *
 * `CORS_ORIGINS` is the truth when it is set. When it is not, the answer is a
 * short, known list rather than every origin: the API's own host, the published
 * console, and the local dev servers. A wildcard in the environment is accepted
 * outside production (that is what local tooling needs) and ignored in
 * production, where reflecting any origin would let any page on the internet
 * call the API with a token it managed to obtain.
 */
function corsOrigins() {
    const raw = env_1.env.corsOrigins.trim();
    if (raw === '*')
        return env_1.isProd ? defaultOrigins() : 'reflect-any';
    if (raw) {
        return raw
            .split(',')
            .map((o) => o.trim().replace(/\/+$/, ''))
            .filter(Boolean);
    }
    return defaultOrigins();
}
function defaultOrigins() {
    const own = env_1.env.publicBaseUrl.replace(/\/+$/, '');
    return [
        own,
        'https://mahmoudalazazy.github.io',
        'http://localhost:5173',
        'http://localhost:8080',
        'http://127.0.0.1:5173',
        'http://127.0.0.1:8080',
    ];
}
/** The cors middleware's origin callback: exact match against the list. */
function corsOriginCheck(origin, callback) {
    const allowed = corsOrigins();
    if (!origin) {
        // Same-origin requests and server-to-server calls send no Origin header.
        callback(null, true);
        return;
    }
    if (allowed === 'reflect-any') {
        callback(null, true);
        return;
    }
    callback(null, allowed.includes(origin.replace(/\/+$/, '')));
}
