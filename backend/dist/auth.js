"use strict";
var __importDefault = (this && this.__importDefault) || function (mod) {
    return (mod && mod.__esModule) ? mod : { "default": mod };
};
Object.defineProperty(exports, "__esModule", { value: true });
exports.hashPassword = hashPassword;
exports.verifyPassword = verifyPassword;
exports.signAccessToken = signAccessToken;
exports.issueTokens = issueTokens;
exports.rotateRefreshToken = rotateRefreshToken;
exports.revokeRefreshToken = revokeRefreshToken;
exports.revokeAllForUser = revokeAllForUser;
exports.getUserById = getUserById;
exports.userFromRequest = userFromRequest;
exports.publicUser = publicUser;
const bcryptjs_1 = __importDefault(require("bcryptjs"));
const jsonwebtoken_1 = __importDefault(require("jsonwebtoken"));
const env_1 = require("./env");
const db_1 = require("./db");
const util_1 = require("./util");
async function hashPassword(plain) {
    return bcryptjs_1.default.hash(plain, 10);
}
async function verifyPassword(plain, hash) {
    // An account created through Google sign-in has no password hash. Comparing
    // against null throws inside bcrypt and surfaces as a 500, which tells a
    // stranger that the address exists; "not this password" is the honest answer.
    if (!hash)
        return false;
    return bcryptjs_1.default.compare(plain, hash);
}
function signAccessToken(user) {
    return jsonwebtoken_1.default.sign({ sub: user.id, role: user.role, email: user.email, typ: 'access', tv: user.token_version ?? 0 }, env_1.env.jwtSecret, { expiresIn: env_1.env.accessTokenTtl, algorithm: 'HS256' });
}
async function issueTokens(user, userAgent) {
    // A token carries the version it was issued at, and every request compares it
    // with the account's current one. Callers hand over the account, not its
    // version, so read it here: a token signed with the wrong version is refused
    // by the very next request, which is what a dead session looks like from the
    // console. Signing out and resetting a password both bump the version.
    let version = user.token_version;
    if (version === undefined) {
        const row = await (0, db_1.one)(`select coalesce(token_version, 0) as token_version from api.users where id = $1`, [user.id]);
        version = Number(row?.token_version ?? 0);
    }
    const access = signAccessToken({ ...user, token_version: version });
    const refresh = (0, util_1.randomToken)(32);
    const expires = (0, util_1.addDays)(env_1.env.refreshTokenTtlDays);
    await (0, db_1.q)(`insert into api.refresh_tokens (user_id, token_hash, expires_at, user_agent) values ($1,$2,$3,$4)`, [user.id, (0, util_1.sha256)(refresh), expires.toISOString(), userAgent?.slice(0, 300) ?? null]);
    return {
        access_token: access,
        refresh_token: refresh,
        token_type: 'Bearer',
        expires_in: env_1.env.accessTokenTtl,
        refresh_expires_in: Math.floor((expires.getTime() - Date.now()) / 1000),
    };
}
async function rotateRefreshToken(rawToken, userAgent) {
    const row = await (0, db_1.one)(`select id, user_id, expires_at, revoked_at from api.refresh_tokens where token_hash = $1`, [(0, util_1.sha256)(rawToken)]);
    if (!row) {
        throw new util_1.ApiError(401, 'invalid_refresh_token', 'Refresh token is invalid, revoked or expired');
    }
    if (row.revoked_at) {
        // A token that was already rotated has come back. Either it was stolen or
        // the copy in the app is being replayed; both mean the whole family is
        // suspect, so every session for the account ends here.
        await revokeAllForUser(row.user_id);
        throw new util_1.ApiError(401, 'refresh_token_reused', 'That refresh token was already used. Sign in again.');
    }
    if (new Date(row.expires_at).getTime() < Date.now()) {
        throw new util_1.ApiError(401, 'invalid_refresh_token', 'Refresh token is invalid, revoked or expired');
    }
    await (0, db_1.q)(`update api.refresh_tokens set revoked_at = now() where id = $1`, [row.id]);
    const user = await getUserById(row.user_id);
    if (!user)
        throw (0, util_1.unauthorized)('Account no longer exists');
    const tokens = await issueTokens(user, userAgent);
    return { tokens, user };
}
async function revokeRefreshToken(rawToken) {
    await (0, db_1.q)(`update api.refresh_tokens set revoked_at = now() where token_hash = $1 and revoked_at is null`, [(0, util_1.sha256)(rawToken)]);
}
async function revokeAllForUser(userId) {
    await (0, db_1.q)(`update api.refresh_tokens set revoked_at = now() where user_id = $1 and revoked_at is null`, [userId]);
    // The access tokens issued so far carry the old version and are refused from
    // their next request on, not when they happen to expire.
    await (0, db_1.q)(`update api.users set token_version = token_version + 1 where id = $1`, [userId]);
}
async function getUserById(id) {
    const row = await (0, db_1.one)(`select u.id, u.email, u.role, u.status, u.full_name, u.avatar_url, coalesce(u.token_version, 0) as token_version,
            c.approval_status as coach_status
       from api.users u
       left join api.coaches c on c.user_id = u.id
      where u.id = $1 and u.deleted_at is null`, [id]);
    if (!row)
        return null;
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
async function userFromRequest(req) {
    const header = String(req.headers['authorization'] || '');
    const match = /^Bearer\s+(.+)$/i.exec(header.trim());
    if (!match)
        return null;
    let payload;
    try {
        payload = jsonwebtoken_1.default.verify(match[1], env_1.env.jwtSecret);
    }
    catch {
        throw (0, util_1.unauthorized)('Access token is invalid or expired');
    }
    if (!payload || payload.typ !== 'access' || !payload.sub)
        throw (0, util_1.unauthorized)('Access token is invalid');
    if (payload.iss && payload.iss !== 'fitclub-api')
        throw (0, util_1.unauthorized)('Access token is invalid');
    const user = await getUserById(String(payload.sub));
    if (!user)
        throw (0, util_1.unauthorized)('Account no longer exists');
    if (Number(payload.tv ?? 0) !== user.token_version) {
        throw (0, util_1.unauthorized)('That session was ended. Sign in again.');
    }
    if (user.status !== 'active')
        throw new util_1.ApiError(403, 'account_suspended', 'This account is suspended');
    return user;
}
function publicUser(u) {
    return {
        id: u.id,
        email: u.email,
        role: u.role,
        full_name: u.full_name,
        status: u.status,
        coach_status: u.coach_status,
    };
}
