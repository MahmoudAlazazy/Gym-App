"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
const zod_1 = require("zod");
const google_auth_library_1 = require("google-auth-library");
const db_1 = require("../db");
const env_1 = require("../env");
const util_1 = require("../util");
const http_1 = require("../http");
const auth_1 = require("../auth");
const ratelimit_1 = require("../ratelimit");
const googleClient = new google_auth_library_1.OAuth2Client();
const googleBody = zod_1.z.object({
    id_token: zod_1.z.string().min(20),
    role: zod_1.z.enum(['client', 'coach']).default('client'),
    full_name: zod_1.z.string().trim().min(1).max(120).optional(),
});
(0, http_1.route)({
    method: 'post',
    path: '/api/auth/google',
    tag: 'Auth',
    summary: 'Sign in with Google (ID token from the app)',
    description: [
        'The fast lane: the app runs Google Sign-In, sends the ID token here, and the server verifies it with Google.',
        'No confirmation email is involved because Google already verified the address. The account is created on first sign-in with the role you send (`client` or `coach`); a coach account is still created as *pending* and needs admin approval before coach actions work.',
        'Returns the same access + refresh token pair as /api/auth/login.',
    ].join('\n\n'),
    auth: 'public',
    body: googleBody,
    responses: {
        '401': 'The Google token is invalid or expired',
        '503': 'Google sign-in is not configured on this server yet',
    },
    handler: async ({ body, req }) => {
        (0, ratelimit_1.rateLimit)(`google:${(0, ratelimit_1.clientIp)(req)}`, 30, 15 * 60_000);
        if (!env_1.env.googleClientIds.length) {
            throw new util_1.ApiError(503, 'google_signin_not_configured', 'Google sign-in is not switched on yet: the server has no GOOGLE_CLIENT_IDS. Use email + password for now.');
        }
        let payload;
        try {
            const ticket = await googleClient.verifyIdToken({ idToken: body.id_token, audience: env_1.env.googleClientIds });
            payload = ticket.getPayload();
        }
        catch (err) {
            throw new util_1.ApiError(401, 'invalid_google_token', 'Google could not verify that sign-in token. Sign in again.', {
                reason: err?.message ?? null,
            });
        }
        if (!payload?.email)
            throw new util_1.ApiError(401, 'invalid_google_token', 'The Google token carries no email address.');
        if (payload.email_verified === false) {
            throw new util_1.ApiError(401, 'google_email_unverified', 'Google reports that email as unverified.');
        }
        const email = String(payload.email).toLowerCase();
        const existing = await (0, db_1.one)(`select id, role, status from api.users where lower(email) = $1`, [email]);
        let created = false;
        let userId;
        if (existing) {
            if (existing.status !== 'active')
                throw new util_1.ApiError(403, 'account_suspended', 'This account is suspended.');
            userId = existing.id;
            await (0, db_1.q)(`update api.users set email_verified_at = coalesce(email_verified_at, now()),
            avatar_url = coalesce(avatar_url, $2), full_name = coalesce(full_name, $3), updated_at = now()
          where id = $1`, [userId, payload.picture ?? null, body.full_name ?? payload.name ?? null]);
        }
        else {
            const row = await (0, db_1.one)(`with new_user as (
           insert into api.users (email, password_hash, role, full_name, avatar_url, email_verified_at)
           values ($1, null, $2, $3, $4, now())
           returning id, role
         ), coach_row as (
           insert into api.coaches (user_id, approval_status)
           select id, 'pending' from new_user where role = 'coach'
           returning user_id
         )
         select id from new_user`, [email, body.role, body.full_name ?? payload.name ?? null, payload.picture ?? null]);
            userId = row.id;
            created = true;
        }
        const user = await (0, auth_1.getUserById)(userId);
        const tokens = await (0, auth_1.issueTokens)({ id: userId, role: user.role, email }, req.headers['user-agent']);
        return {
            status: created ? 'account_created' : 'signed_in',
            is_new_user: created,
            user: (0, auth_1.publicUser)(user),
            ...tokens,
            next_step: user.role === 'coach'
                ? created
                    ? 'Send the coach application (POST /api/coach/application). Coach endpoints unlock after an admin approves.'
                    : 'Coach account ready.'
                : created
                    ? 'Fill the questionnaire (POST /api/client/goal-profile), then pick a coach.'
                    : 'Welcome back.',
        };
    },
});
