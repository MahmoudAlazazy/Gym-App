import bcrypt from 'bcryptjs';
import jwt from 'jsonwebtoken';
import { env, isProd } from './env';
import { one, q } from './db';
import { ApiError, addDays, randomToken, sha256, unauthorized } from './util';

export type Role = 'client' | 'coach' | 'admin';

export interface AuthUser {
  id: string;
  email: string;
  role: Role;
  status: string;
  full_name: string | null;
  avatar_url: string | null;
  coach_status: string | null;
  /**
   * Bumped whenever every existing session for the account must stop working
   * (password change, password reset, refresh-token reuse). The access token
   * carries the value it was minted with, so an old token dies immediately
   * instead of living out its 15 minutes.
   */
  token_version: number;
}

export async function hashPassword(plain: string): Promise<string> {
  return bcrypt.hash(plain, 10);
}
export async function verifyPassword(plain: string, hash: string | null | undefined): Promise<boolean> {
  // An account created through Google sign-in has no password hash. Comparing
  // against null throws inside bcrypt and surfaces as a 500, which tells a
  // stranger that the address exists; "not this password" is the honest answer.
  if (!hash) return false;
  return bcrypt.compare(plain, hash);
}

export function signAccessToken(user: { id: string; role: Role; email: string; token_version?: number }): string {
  return jwt.sign(
    { sub: user.id, role: user.role, email: user.email, typ: 'access', tv: user.token_version ?? 0 },
    env.jwtSecret,
    { expiresIn: env.accessTokenTtl, algorithm: 'HS256' },
  );
}

export interface TokenPair {
  access_token: string;
  refresh_token: string;
  token_type: 'Bearer';
  expires_in: number;
  refresh_expires_in: number;
}

export async function issueTokens(
  user: { id: string; role: Role; email: string; token_version?: number },
  userAgent?: string,
): Promise<TokenPair> {
  // A token carries the version it was issued at, and every request compares it
  // with the account's current one. Callers hand over the account, not its
  // version, so read it here: a token signed with the wrong version is refused
  // by the very next request, which is what a dead session looks like from the
  // console. Signing out and resetting a password both bump the version.
  let version = user.token_version;
  if (version === undefined) {
    const row = await one<{ token_version: number }>(
      `select coalesce(token_version, 0) as token_version from api.users where id = $1`,
      [user.id],
    );
    version = Number(row?.token_version ?? 0);
  }
  const access = signAccessToken({ ...user, token_version: version });
  const refresh = randomToken(32);
  const expires = addDays(env.refreshTokenTtlDays);
  await q(
    `insert into api.refresh_tokens (user_id, token_hash, expires_at, user_agent) values ($1,$2,$3,$4)`,
    [user.id, sha256(refresh), expires.toISOString(), userAgent?.slice(0, 300) ?? null],
  );
  return {
    access_token: access,
    refresh_token: refresh,
    token_type: 'Bearer',
    expires_in: env.accessTokenTtl,
    refresh_expires_in: Math.floor((expires.getTime() - Date.now()) / 1000),
  };
}

export async function rotateRefreshToken(rawToken: string, userAgent?: string): Promise<{ tokens: TokenPair; user: AuthUser }> {
  const row = await one<{ id: string; user_id: string; expires_at: string; revoked_at: string | null }>(
    `select id, user_id, expires_at, revoked_at from api.refresh_tokens where token_hash = $1`,
    [sha256(rawToken)],
  );
  if (!row) {
    throw new ApiError(401, 'invalid_refresh_token', 'Refresh token is invalid, revoked or expired');
  }
  if (row.revoked_at) {
    // A token that was already rotated has come back. Either it was stolen or
    // the copy in the app is being replayed; both mean the whole family is
    // suspect, so every session for the account ends here.
    await revokeAllForUser(row.user_id);
    throw new ApiError(401, 'refresh_token_reused', 'That refresh token was already used. Sign in again.');
  }
  if (new Date(row.expires_at).getTime() < Date.now()) {
    throw new ApiError(401, 'invalid_refresh_token', 'Refresh token is invalid, revoked or expired');
  }
  await q(`update api.refresh_tokens set revoked_at = now() where id = $1`, [row.id]);
  const user = await getUserById(row.user_id);
  if (!user) throw unauthorized('Account no longer exists');
  const tokens = await issueTokens(user, userAgent);
  return { tokens, user };
}

export async function revokeRefreshToken(rawToken: string): Promise<void> {
  await q(`update api.refresh_tokens set revoked_at = now() where token_hash = $1 and revoked_at is null`, [sha256(rawToken)]);
}

export async function revokeAllForUser(userId: string): Promise<void> {
  await q(`update api.refresh_tokens set revoked_at = now() where user_id = $1 and revoked_at is null`, [userId]);
  // The access tokens issued so far carry the old version and are refused from
  // their next request on, not when they happen to expire.
  await q(`update api.users set token_version = token_version + 1 where id = $1`, [userId]);
}

export async function getUserById(id: string): Promise<AuthUser | null> {
  const row = await one<any>(
    `select u.id, u.email, u.role, u.status, u.full_name, u.avatar_url, coalesce(u.token_version, 0) as token_version,
            c.approval_status as coach_status
       from api.users u
       left join api.coaches c on c.user_id = u.id
      where u.id = $1 and u.deleted_at is null`,
    [id],
  );
  if (!row) return null;
  return {
    id: row.id,
    email: row.email,
    role: row.role,
    status: row.status,
    full_name: row.full_name,
    avatar_url: row.avatar_url ?? null,
    coach_status: row.coach_status ?? null,
    token_version: Number(row.token_version ?? 0),
  };
}

/* --------------------------- the session cookie --------------------------- */

/**
 * The console's session, in a cookie the page's own JavaScript cannot read.
 *
 * The token used to sit in local storage, where any script that managed to run
 * on the document could read a refresh token valid for a month. A cookie marked
 * HttpOnly is not reachable from script at all, and SameSite=Lax means another
 * site cannot make the browser send it. The apps keep using the Bearer header
 * they already send: this is another way in, not a replacement.
 */
export const ACCESS_COOKIE = 'fitclub_at';
export const REFRESH_COOKIE = 'fitclub_rt';

/** Where the refresh cookie is sent: the auth routes, and nowhere else. */
const REFRESH_COOKIE_PATH = '/api/v1/auth';

function cookieValue(req: { headers: Record<string, any> }, name: string): string | null {
  const raw = String(req.headers.cookie || '');
  for (const part of raw.split(';')) {
    const index = part.indexOf('=');
    if (index < 0) continue;
    if (part.slice(0, index).trim() !== name) continue;
    return decodeURIComponent(part.slice(index + 1).trim());
  }
  return null;
}

function cookieHeader(name: string, value: string, maxAgeSeconds: number, path: string): string {
  const bits = [`${name}=${encodeURIComponent(value)}`, `Path=${path}`, 'HttpOnly', 'SameSite=Lax', `Max-Age=${maxAgeSeconds}`];
  // A Secure cookie is not stored over plain HTTP, which is what localhost is.
  if (isProd) bits.push('Secure');
  return bits.join('; ');
}

/** The pair of cookies that carry a session, for a browser that asked for one. */
export function sessionCookies(tokens: TokenPair): string[] {
  return [
    cookieHeader(ACCESS_COOKIE, tokens.access_token, tokens.expires_in, '/'),
    cookieHeader(REFRESH_COOKIE, tokens.refresh_token, env.refreshTokenTtlDays * 24 * 60 * 60, REFRESH_COOKIE_PATH),
  ];
}

/** Both cookies, expired: what a sign-out sends. */
export function clearedSessionCookies(): string[] {
  return [cookieHeader(ACCESS_COOKIE, '', 0, '/'), cookieHeader(REFRESH_COOKIE, '', 0, REFRESH_COOKIE_PATH)];
}

/** The refresh token a request carries in its cookie, if any. */
export function refreshTokenFromCookie(req: { headers: Record<string, any> }): string | null {
  return cookieValue(req, REFRESH_COOKIE);
}

/**
 * Where a request's identity came from.
 *
 * A write that arrives on a cookie can be made by another site on the browser's
 * behalf unless the server checks; a write that arrives with a Bearer token
 * cannot, because no other site has the token. The routes use this to decide
 * whether an origin check is owed.
 */
export function authSource(req: { headers: Record<string, any> }): 'bearer' | 'cookie' | null {
  const header = String(req.headers['authorization'] || '').trim();
  if (/^Bearer\s+\S+/i.test(header)) return 'bearer';
  if (cookieValue(req, ACCESS_COOKIE)) return 'cookie';
  return null;
}

/** The account a raw access token names, or the refusal that says why not. */
async function userFromAccessToken(raw: string): Promise<AuthUser> {
  let payload: any;
  try {
    payload = jwt.verify(raw, env.jwtSecret);
  } catch {
    throw unauthorized('Access token is invalid or expired');
  }
  if (!payload || payload.typ !== 'access' || !payload.sub) throw unauthorized('Access token is invalid');
  if (payload.iss && payload.iss !== 'fitclub-api') throw unauthorized('Access token is invalid');
  const user = await getUserById(String(payload.sub));
  if (!user) throw unauthorized('Account no longer exists');
  if (Number(payload.tv ?? 0) !== user.token_version) {
    throw unauthorized('That session was ended. Sign in again.');
  }
  if (user.status !== 'active') throw new ApiError(403, 'account_suspended', 'This account is suspended');
  return user;
}

export async function userFromRequest(req: { headers: Record<string, any> }): Promise<AuthUser | null> {
  const header = String(req.headers['authorization'] || '');
  const match = /^Bearer\s+(.+)$/i.exec(header.trim());
  // A Bearer token is sent on purpose by a client that means to use it, so a bad
  // one is refused as such. The apps keep sending the header.
  if (match) return userFromAccessToken(match[1]);
  // No header means the console's browser session: its token is in a cookie the
  // page cannot read, and the browser sends that cookie on every request to this
  // origin, sign-in included. So a stale one is the absence of a session, not a
  // refusal: refusing here would answer every sign-in attempt with 401 until the
  // admin cleared the cookie by hand.
  const cookie = cookieValue(req, ACCESS_COOKIE);
  if (!cookie) return null;
  try {
    return await userFromAccessToken(cookie);
  } catch {
    return null;
  }
}

export function publicUser(u: AuthUser) {
  return {
    id: u.id,
    email: u.email,
    role: u.role,
    full_name: u.full_name,
    status: u.status,
    coach_status: u.coach_status,
  };
}
