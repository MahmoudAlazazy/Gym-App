import crypto from 'crypto';
import fs from 'fs';
import path from 'path';
import { NextFunction, Request, Response } from 'express';
import { env, isProd } from './env';

/**
 * Response headers every answer carries.
 *
 * Set here rather than through a dependency so the set is visible in one place
 * and cannot drift between routes. The file endpoints add their own
 * `Content-Disposition` and a locked-down CSP on top of these.
 */
export function securityHeaders(req: Request, res: Response, next: NextFunction): void {
  res.setHeader('X-Content-Type-Options', 'nosniff');
  res.setHeader('X-Frame-Options', 'DENY');
  res.setHeader('Referrer-Policy', 'no-referrer');
  res.setHeader('Permissions-Policy', 'geolocation=(), microphone=(), camera=()');
  res.setHeader('Cross-Origin-Opener-Policy', 'same-origin');
  res.setHeader('Cross-Origin-Resource-Policy', 'same-site');
  if (isProd) {
    // The API is only reachable over TLS on Render, so the browser may as well
    // be told never to try plain HTTP again.
    res.setHeader('Strict-Transport-Security', 'max-age=31536000; includeSubDomains');
  }
  next();
}

/** The Swagger page loads its CSS and JS from a CDN and runs one inline script. */
export function docsCsp(): string {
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

/**
 * The console's content policy.
 *
 * The console keeps its session in local storage, so any script that manages to
 * run on the document can read a long-lived refresh token. There was no policy
 * at all: this is the one the document needs, and nothing more. Its own bundle,
 * its own fonts and images, its own API, and the inline boot script by hash
 * rather than by allowing inline script outright.
 */
export function consoleCsp(scriptHashes: string[], apiOrigin = ''): string {
  const api = apiOrigin.replace(/\/+$/, '');
  const scripts = ["'self'", ...scriptHashes.map((hash) => `'sha256-${hash}'`)].join(' ');
  return [
    "default-src 'self'",
    `script-src ${scripts}`,
    // Inline style attributes are part of the design system's screens.
    "style-src 'self' 'unsafe-inline'",
    `img-src 'self' data: blob:${api ? ` ${api}` : ''}`,
    "font-src 'self' data:",
    `connect-src 'self'${api ? ` ${api}` : ''}`,
    "media-src 'self' blob:",
    "object-src 'none'",
    "base-uri 'none'",
    "frame-ancestors 'none'",
    "form-action 'self'",
  ].join('; ');
}

/**
 * The hashes of the inline scripts in the console's own index.html.
 *
 * Read once at startup from the build that is actually on disk, so the policy
 * and the document it protects can never drift apart.
 */
export function consoleScriptHashes(consoleDir: string): string[] {
  try {
    const html = fs.readFileSync(path.join(consoleDir, 'index.html'), 'utf8');
    const hashes: string[] = [];
    for (const match of html.matchAll(/<script(?![^>]*\bsrc=)[^>]*>([\s\S]*?)<\/script>/gi)) {
      hashes.push(crypto.createHash('sha256').update(match[1]).digest('base64'));
    }
    return hashes;
  } catch {
    // No console build on disk: the header is simply not set.
    return [];
  }
}

/** An uploaded file is never a document: it may not load anything or run anything. */
export function fileCsp(): string {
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
export function corsOrigins(): string[] | 'reflect-any' {
  const raw = env.corsOrigins.trim();
  if (raw === '*') return isProd ? defaultOrigins() : 'reflect-any';
  if (raw) {
    return raw
      .split(',')
      .map((o) => o.trim().replace(/\/+$/, ''))
      .filter(Boolean);
  }
  return defaultOrigins();
}

function defaultOrigins(): string[] {
  const own = env.publicBaseUrl.replace(/\/+$/, '');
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
export function corsOriginCheck(
  origin: string | undefined,
  callback: (err: Error | null, allow?: boolean) => void,
): void {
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

/* ------------------------- uploaded files ------------------------- */

/**
 * How long a file link minted by the API stays usable.
 *
 * A file URL used to be a bare capability: anyone who ever saw it, in a log, a
 * screenshot or a shared message, could read someone's bank-transfer receipt
 * for as long as the row existed. Now the URL only works when the API signed it
 * for a signed-in caller, and only for this long.
 */
export const UPLOAD_LINK_TTL_SECONDS = 12 * 60 * 60;

function uploadSignature(id: string, exp: number): string {
  return crypto
    .createHmac('sha256', env.jwtSecret)
    .update(`upload:${id}:${exp}`)
    .digest('base64url');
}

/** A signature and expiry for one upload, appended to its URL as a query. */
export function uploadLinkQuery(id: string, nowSeconds = Math.floor(Date.now() / 1000)): string {
  const exp = nowSeconds + UPLOAD_LINK_TTL_SECONDS;
  return `exp=${exp}&sig=${uploadSignature(id, exp)}`;
}

/** True only for a signature this server minted, for this id, not yet expired. */
export function uploadLinkValid(
  id: string,
  expRaw: unknown,
  sigRaw: unknown,
  nowSeconds = Math.floor(Date.now() / 1000),
): boolean {
  const exp = Number(expRaw);
  const sig = String(sigRaw ?? '');
  if (!sig || !Number.isFinite(exp) || exp < nowSeconds) return false;
  const want = uploadSignature(id, exp);
  const a = Buffer.from(sig);
  const b = Buffer.from(want);
  return a.length === b.length && crypto.timingSafeEqual(a, b);
}

const UPLOAD_PATH = /\/api\/(?:v1\/)?uploads\/([0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12})(?![0-9a-z-])/i;

/**
 * Signs every uploaded-file URL in a response body.
 *
 * One place, so no route can hand out a bare link by forgetting to sign it: the
 * app and the console keep using the URL the API gave them, and nothing about
 * how a screen loads an image changes.
 */
export function signUploadUrls<T>(value: T, depth = 0): T {
  if (depth > 12 || value === null || value === undefined) return value;
  if (typeof value === 'string') {
    const match = UPLOAD_PATH.exec(value);
    if (!match || /[?&]sig=/.test(value)) return value;
    const separator = value.includes('?') ? '&' : '?';
    return `${value}${separator}${uploadLinkQuery(match[1])}` as unknown as T;
  }
  if (Array.isArray(value)) return value.map((item) => signUploadUrls(item, depth + 1)) as unknown as T;
  if (typeof value === 'object') {
    // Only a plain object is rebuilt. A Date, a Buffer or a class instance keeps
    // its own prototype, and rebuilding it from its entries would erase it: a
    // Date has no entries, so it came out as {} and every screen showing that
    // timestamp fell over on a value it could not read.
    const proto = Object.getPrototypeOf(value);
    if (proto !== Object.prototype && proto !== null) return value;
    const out: Record<string, unknown> = {};
    for (const [key, item] of Object.entries(value as Record<string, unknown>)) {
      out[key] = signUploadUrls(item, depth + 1);
    }
    return out as unknown as T;
  }
  return value;
}
