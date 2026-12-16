"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.LOGIN_LOCK_MINUTES = exports.MAX_FAILED_LOGINS = void 0;
const zod_1 = require("zod");
const db_1 = require("../db");
const env_1 = require("../env");
const util_1 = require("../util");
const http_1 = require("../http");
const auth_1 = require("../auth");
const mailer_1 = require("../mailer");
const ratelimit_1 = require("../ratelimit");
const emailSchema = zod_1.z.string().trim().toLowerCase().email().max(200);
// Matches the rule the client app already enforces on its form (6 characters).
const passwordSchema = zod_1.z.string().min(6, 'Password must be at least 6 characters').max(72);
const registerBody = zod_1.z.object({
    email: emailSchema,
    password: passwordSchema,
    full_name: zod_1.z.string().trim().min(1).max(120).optional(),
    phone: zod_1.z.string().trim().max(32).optional(),
    role: zod_1.z.enum(['client', 'coach']).default('client'),
});
const verifyBody = zod_1.z.object({
    email: emailSchema,
    code: zod_1.z.string().trim().regex(/^\d{4,8}$/, 'The code is the number from the email'),
});
const loginBody = zod_1.z.object({
    email: emailSchema,
    password: zod_1.z.string().min(1).max(72),
});
const refreshBody = zod_1.z.object({ refresh_token: zod_1.z.string().min(10) });
/** Wrong reset codes allowed before that reset is burned. */
const MAX_RESET_ATTEMPTS = 8;
const forgotBody = zod_1.z.object({ email: emailSchema });
const resetBody = zod_1.z
    .object({
    token: zod_1.z.string().min(10).optional(),
    email: emailSchema.optional(),
    code: zod_1.z.string().trim().regex(/^\d{4,8}$/).optional(),
    password: passwordSchema,
})
    .refine((v) => !!v.token || (!!v.email && !!v.code), {
    message: 'Send either token, or email + code',
});
// A phone the club could actually dial: digits with an optional leading +,
// and the separators people type. An empty string is allowed because it is how
// the app clears a number the client no longer wants on file.
const phoneSchema = zod_1.z
    .string()
    .trim()
    .max(32)
    .refine((value) => value === '' || /^\+?[0-9][0-9\s()-]{6,19}$/.test(value), {
    message: 'Enter a phone number, or leave it empty.',
});
const updateMeBody = zod_1.z.object({
    full_name: zod_1.z.string().trim().min(1, 'The name cannot be empty').max(120).optional(),
    phone: phoneSchema.optional(),
    avatar_url: zod_1.z.string().trim().max(500).optional(),
});
const changePasswordBody = zod_1.z.object({
    current_password: zod_1.z.string().min(1).max(72),
    new_password: passwordSchema,
});
function verificationLink(token) {
    return `${env_1.env.publicBaseUrl}/api/auth/verify-email/confirm?token=${token}`;
}
function resetLink(token) {
    return `${env_1.env.publicBaseUrl}/api/auth/reset-password/confirm?token=${token}`;
}
async function createVerifiedAccount(email, passwordHash, fullName, role, phone = null, emailConfirmed = true) {
    return (0, db_1.one)(`with new_user as (
       insert into api.users (email, password_hash, role, full_name, phone, email_verified_at)
       values ($1, $2, $3, $4, $5, case when $6 then now() else null end)
       returning id, email, role, full_name, status
     ), coach_row as (
       insert into api.coaches (user_id, approval_status)
       select id, 'pending' from new_user where role = 'coach'
       returning user_id
     )
     select n.id, n.email, n.role, n.full_name, n.status,
            (select approval_status from api.coaches c where c.user_id = n.id) as coach_status
       from new_user n`, [email, passwordHash, role, fullName, phone, emailConfirmed]);
}
/* ---------------------------- register ---------------------------- */
(0, http_1.route)({
    method: 'post',
    path: '/api/auth/register',
    tag: 'Auth',
    summary: 'Sign up: creates the account, or emails a code first when verification is required',
    description: 'With `REQUIRE_EMAIL_VERIFICATION=true` the account is **not** created here: it is created only when the emailed code or link is used (POST /api/auth/verify-email). With it false (the launch-phase setting, used because no sender is verified yet) the account is created and marked active immediately, the answer carries the token pair, and the email address is **unverified** until verification is switched back on.',
    auth: 'public',
    body: registerBody,
    responses: { '409': 'That email already has an account', '429': 'Too many attempts' },
    handler: async ({ body, req }) => (0, util_1.idempotent)({
        key: (0, util_1.requestKey)(req.headers),
        route: 'POST /api/auth/register',
        userId: null,
        run: async () => {
            (0, ratelimit_1.rateLimit)(`register:${(0, ratelimit_1.clientIp)(req)}`, 20, 15 * 60_000);
            (0, ratelimit_1.rateLimit)(`register:${body.email}`, 5, 15 * 60_000);
            // Any existing row is a conflict, verified or not. The launch-phase flow
            // creates accounts with email_verified_at null, so gating on that flag let a
            // second signup for the same address reach the insert and come back as a
            // database error instead of an honest answer.
            const existing = await (0, db_1.one)(`select id, email_verified_at, status from api.users where lower(email) = $1 and deleted_at is null`, [body.email]);
            if (existing) {
                throw (0, util_1.conflict)('This email already has an account. Log in instead.', 'email_already_registered');
            }
            const passwordHash = await (0, auth_1.hashPassword)(body.password);
            // Launch phase: no sender is verified yet, so the account is created and
            // the person is signed in straight away. The email is left unverified on
            // purpose and the whole code flow below stays intact for the day
            // REQUIRE_EMAIL_VERIFICATION goes back to true.
            if (!env_1.env.requireEmailVerification) {
                const created = await createVerifiedAccount(body.email, passwordHash, body.full_name ?? null, body.role, body.phone ?? null, false);
                const tokens = await (0, auth_1.issueTokens)({ id: created.id, role: created.role, email: created.email }, req.headers['user-agent']);
                const user = await (0, auth_1.getUserById)(created.id);
                return {
                    status: 'account_created',
                    email_verified: false,
                    message: 'Account created. Email confirmation is switched off for now, so you can sign in.',
                    email: body.email,
                    role: created.role,
                    user: (0, auth_1.publicUser)(user),
                    ...tokens,
                };
            }
            const code = (0, util_1.randomCode)(6);
            const token = (0, util_1.randomToken)(32);
            const expiresAt = (0, util_1.addMinutes)(env_1.env.verificationCodeTtlMinutes);
            await (0, db_1.q)(`insert into api.pending_registrations (email, password_hash, full_name, role, code_hash, token_hash, expires_at, attempts, last_sent_at, phone)
       values ($1,$2,$3,$4,$5,$6,$7,0,now(),$8)
       on conflict (lower(email)) do update
         set password_hash = excluded.password_hash,
             full_name = excluded.full_name,
             role = excluded.role,
             code_hash = excluded.code_hash,
             token_hash = excluded.token_hash,
             expires_at = excluded.expires_at,
             attempts = 0,
             phone = excluded.phone,
             last_sent_at = now()`, [body.email, passwordHash, body.full_name ?? null, body.role, (0, util_1.sha256)(code), (0, util_1.sha256)(token), expiresAt.toISOString(), body.phone ?? null]);
            const mail = (0, mailer_1.verificationEmail)({
                name: body.full_name ?? null,
                code,
                link: verificationLink(token),
                minutes: env_1.env.verificationCodeTtlMinutes,
                role: body.role,
            });
            const sent = await (0, mailer_1.sendMail)({ to: body.email, ...mail });
            return {
                status: sent.delivered ? 'verification_sent' : 'verification_not_sent',
                message: sent.delivered
                    ? 'Check your inbox. Enter the 6-digit code in the app, or open the link in the email, to finish creating the account.'
                    : 'The confirmation email could not be sent right now. Try "resend" in a minute.',
                email: body.email,
                role: body.role,
                code_ttl_minutes: env_1.env.verificationCodeTtlMinutes,
                email_transport: sent.transport,
                email_preview_url: sent.preview_url ?? null,
            };
        },
    }),
});
/* ---------------------------- verify ---------------------------- */
(0, http_1.route)({
    method: 'post',
    path: '/api/auth/verify-email',
    tag: 'Auth',
    summary: 'Finish a signup with the 6-digit code',
    description: 'Creates the account, marks the email confirmed and returns access + refresh tokens.',
    auth: 'public',
    body: verifyBody,
    responses: { '400': 'Wrong or expired code' },
    handler: async ({ body, req }) => {
        (0, ratelimit_1.rateLimit)(`verify:${(0, ratelimit_1.clientIp)(req)}`, 20, 15 * 60_000);
        const pending = await (0, db_1.one)(`select * from api.pending_registrations where lower(email) = $1`, [body.email]);
        if (!pending)
            throw (0, util_1.badRequest)('No pending signup for this email. Register first.');
        if (new Date(pending.expires_at).getTime() < Date.now()) {
            throw (0, util_1.badRequest)('That code has expired. Ask for a new one with /api/auth/resend-verification.');
        }
        if (pending.attempts >= 8) {
            throw new util_1.ApiError(429, 'too_many_attempts', 'Too many wrong codes. Register again to get a fresh one.');
        }
        if ((0, util_1.sha256)(body.code) !== pending.code_hash) {
            await (0, db_1.q)(`update api.pending_registrations set attempts = attempts + 1 where id = $1`, [pending.id]);
            throw (0, util_1.badRequest)('That code is not correct.');
        }
        const created = await createVerifiedAccount(pending.email, pending.password_hash, pending.full_name, pending.role, pending.phone ?? null);
        await (0, db_1.q)(`delete from api.pending_registrations where id = $1`, [pending.id]);
        const user = await (0, auth_1.getUserById)(created.id);
        const tokens = await (0, auth_1.issueTokens)({ id: created.id, role: created.role, email: created.email }, req.headers['user-agent']);
        return {
            status: 'account_created',
            user: (0, auth_1.publicUser)(user),
            ...tokens,
            next_step: created.role === 'coach'
                ? 'Send the coach application (POST /api/coach/application). Coach endpoints stay locked until an admin approves.'
                : 'Fill the questionnaire (POST /api/client/goal-profile), then pick a coach.',
        };
    },
});
function confirmPage(opts) {
    const color = opts.ok ? '#12a150' : '#d93f3f';
    return `<!doctype html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
  <title>${opts.title} · ${env_1.env.appName}</title></head>
  <body style="margin:0;font-family:-apple-system,Segoe UI,Roboto,Helvetica,Arial,sans-serif;background:#0f1115;display:flex;min-height:100vh;align-items:center;justify-content:center;padding:20px">
    <div style="max-width:480px;background:#fff;border-radius:16px;padding:32px;text-align:center">
      <div style="font-size:12px;letter-spacing:.2em;color:#8a8f98;font-weight:700">${env_1.env.appName}</div>
      <h1 style="font-size:22px;margin:14px 0 8px;color:${color}">${opts.title}</h1>
      ${opts.lines.map((l) => `<p style="color:#4a5058;font-size:15px;line-height:1.6;margin:6px 0">${l}</p>`).join('')}
      <p style="color:#8a8f98;font-size:13px;margin-top:22px">You can close this page.</p>
    </div>
  </body></html>`;
}
(0, http_1.route)({
    method: 'get',
    path: '/api/auth/verify-email/confirm',
    tag: 'Auth',
    summary: 'Open the confirmation link from the email (browser page)',
    description: 'Creates the account when the link is valid and renders an HTML page telling the person what to do next.',
    auth: 'public',
    query: zod_1.z.object({ token: zod_1.z.string().min(10) }),
    responses: { '200': 'HTML confirmation page (success or expired)' },
    handler: async ({ query, res }) => {
        const pending = await (0, db_1.one)(`select * from api.pending_registrations where token_hash = $1`, [(0, util_1.sha256)(query.token)]);
        if (!pending || new Date(pending.expires_at).getTime() < Date.now()) {
            res.status(200).send(confirmPage({
                ok: false,
                title: 'Link expired or already used',
                lines: [
                    'This confirmation link is no longer valid.',
                    'Open the app and ask for a new confirmation email, then use the 6-digit code from it.',
                ],
            }));
            return;
        }
        const created = await createVerifiedAccount(pending.email, pending.password_hash, pending.full_name, pending.role, pending.phone ?? null);
        await (0, db_1.q)(`delete from api.pending_registrations where id = $1`, [pending.id]);
        res.status(200).send(confirmPage({
            ok: true,
            title: 'Email confirmed',
            lines: [
                `Your ${created.role === 'coach' ? 'coach' : 'client'} account for <b>${pending.email}</b> is ready.`,
                created.role === 'coach'
                    ? 'Open the coach app and log in, then send your coach application. Coach screens unlock after an admin approves.'
                    : 'Open the app and log in with the password you chose.',
                'تم تأكيد بريدك. افتح التطبيق وسجّل الدخول بكلمة السر التي اخترتها.',
            ],
        }));
    },
});
(0, http_1.route)({
    method: 'post',
    path: '/api/auth/resend-verification',
    tag: 'Auth',
    summary: 'Send a fresh confirmation code and link',
    auth: 'public',
    body: zod_1.z.object({ email: emailSchema }),
    responses: { '429': 'Too many attempts' },
    handler: async ({ body, req }) => {
        (0, ratelimit_1.rateLimit)(`resend:${body.email}`, 3, 10 * 60_000);
        (0, ratelimit_1.rateLimit)(`resend-ip:${(0, ratelimit_1.clientIp)(req)}`, 10, 10 * 60_000);
        const pending = await (0, db_1.one)(`select * from api.pending_registrations where lower(email) = $1`, [body.email]);
        if (!pending) {
            return { status: 'nothing_pending', message: 'There is no unfinished signup for that address. Register first.' };
        }
        const code = (0, util_1.randomCode)(6);
        const token = (0, util_1.randomToken)(32);
        const expiresAt = (0, util_1.addMinutes)(env_1.env.verificationCodeTtlMinutes);
        await (0, db_1.q)(`update api.pending_registrations set code_hash=$2, token_hash=$3, expires_at=$4, attempts=0, last_sent_at=now() where id=$1`, [pending.id, (0, util_1.sha256)(code), (0, util_1.sha256)(token), expiresAt.toISOString()]);
        const mail = (0, mailer_1.verificationEmail)({
            name: pending.full_name,
            code,
            link: verificationLink(token),
            minutes: env_1.env.verificationCodeTtlMinutes,
            role: pending.role,
        });
        const sent = await (0, mailer_1.sendMail)({ to: pending.email, ...mail });
        return {
            status: sent.delivered ? 'verification_sent' : 'verification_not_sent',
            email: pending.email,
            code_ttl_minutes: env_1.env.verificationCodeTtlMinutes,
            email_transport: sent.transport,
            email_preview_url: sent.preview_url ?? null,
        };
    },
});
/* ---------------------------- login ---------------------------- */
/** Wrong passwords allowed before the account locks, and for how long. */
exports.MAX_FAILED_LOGINS = 5;
exports.LOGIN_LOCK_MINUTES = 15;
/**
 * Count one wrong password and lock the account once the count reaches the cap.
 * The counter is per account, not per address, so a distributed attempt against
 * one email meets the same wall as a single one.
 */
async function registerFailedLogin(userId, current) {
    const next = current + 1;
    if (next >= exports.MAX_FAILED_LOGINS) {
        await (0, db_1.q)(`update api.users set failed_login_count = 0, locked_until = now() + ($2 || ' minutes')::interval where id = $1`, [userId, String(exports.LOGIN_LOCK_MINUTES)]);
        return;
    }
    await (0, db_1.q)(`update api.users set failed_login_count = $2 where id = $1`, [userId, next]);
}
(0, http_1.route)({
    method: 'post',
    path: '/api/auth/login',
    tag: 'Auth',
    summary: 'Log in with email and password',
    description: 'Returns a short-lived access token (15 min by default) and a refresh token. Refused until the email is confirmed.',
    auth: 'public',
    body: loginBody,
    responses: { '401': 'Wrong email or password', '403': 'Email not confirmed yet, or account suspended' },
    handler: async ({ body, req }) => {
        (0, ratelimit_1.rateLimit)(`login:${(0, ratelimit_1.clientIp)(req)}`, 25, 15 * 60_000);
        (0, ratelimit_1.rateLimit)(`login:${body.email}`, 10, 15 * 60_000);
        const row = await (0, db_1.one)(`select id, email, role, password_hash, email_verified_at, status, deleted_at,
              coalesce(failed_login_count, 0) as failed_login_count, locked_until
         from api.users where lower(email) = $1`, [body.email]);
        if (!row)
            throw (0, util_1.unauthorized)('Wrong email or password.');
        // The lockout lives on the account, so it holds across instances and across
        // a restart of the in-process limiter above.
        if (row.locked_until && new Date(row.locked_until).getTime() > Date.now()) {
            const minutes = Math.max(1, Math.ceil((new Date(row.locked_until).getTime() - Date.now()) / 60_000));
            throw new util_1.ApiError(423, 'account_locked', `Too many wrong passwords. Try again in ${minutes} minutes.`, {
                retry_after_seconds: minutes * 60,
            });
        }
        const ok = await (0, auth_1.verifyPassword)(body.password, row.password_hash);
        if (!ok) {
            await registerFailedLogin(row.id, Number(row.failed_login_count ?? 0));
            throw (0, util_1.unauthorized)('Wrong email or password.');
        }
        if (Number(row.failed_login_count ?? 0) > 0 || row.locked_until) {
            await (0, db_1.q)(`update api.users set failed_login_count = 0, locked_until = null where id = $1`, [row.id]);
        }
        if (!row.email_verified_at && env_1.env.requireEmailVerification) {
            throw new util_1.ApiError(403, 'email_not_verified', 'Confirm your email first. Use the code from the email or ask for a new one.');
        }
        if (row.deleted_at) {
            // The password was right, so naming the state tells the owner something a
            // stranger could not have learned from this answer.
            throw new util_1.ApiError(403, 'account_deleted', 'This account was deleted and cannot be used again.');
        }
        if (row.status !== 'active')
            throw new util_1.ApiError(403, 'account_suspended', 'This account is suspended.');
        const tokens = await (0, auth_1.issueTokens)({ id: row.id, role: row.role, email: row.email }, req.headers['user-agent']);
        const user = await (0, auth_1.getUserById)(row.id);
        return { user: (0, auth_1.publicUser)(user), ...tokens };
    },
});
(0, http_1.route)({
    method: 'get',
    path: '/api/auth/me',
    tag: 'Auth',
    summary: 'The signed-in account, with role-specific extras',
    auth: 'any',
    handler: async ({ user }) => {
        // The whole account, not a hand-picked subset: the profile screen edits
        // the phone and the name, and a read that leaves the phone out made a
        // number on file look like no number at all.
        const row = await (0, db_1.one)(`select id, email, role, full_name, phone, avatar_url, status, email_verified_at, created_at
         from api.users where id = $1`, [user.id]);
        let coach = null;
        let subscription = null;
        if (user.role === 'coach') {
            coach = await (0, db_1.one)(`select * from api.coaches where user_id = $1`, [user.id]);
        }
        if (user.role === 'client') {
            subscription = await (0, db_1.one)(`select s.id, s.status, s.started_at, s.current_period_end, c.user_id as coach_id, u.full_name as coach_name
           from api.subscriptions s
           join api.coaches c on c.user_id = s.coach_id
           join api.users u on u.id = c.user_id
          where s.client_id = $1 and s.status in ('active','past_due')
          order by s.created_at desc limit 1`, [user.id]);
        }
        return {
            user: { ...row, coach_status: user.coach_status ?? null },
            coach,
            subscription,
        };
    },
});
(0, http_1.route)({
    method: 'post',
    path: '/api/auth/refresh',
    tag: 'Auth',
    summary: 'Exchange a refresh token for a new pair',
    auth: 'public',
    body: refreshBody,
    responses: { '401': 'Refresh token invalid, revoked or expired' },
    handler: async ({ body, req }) => {
        const { tokens, user } = await (0, auth_1.rotateRefreshToken)(body.refresh_token, req.headers['user-agent']);
        return { user: (0, auth_1.publicUser)(user), ...tokens };
    },
});
(0, http_1.route)({
    method: 'post',
    path: '/api/auth/logout',
    tag: 'Auth',
    summary: 'Revoke a refresh token',
    auth: 'public',
    body: refreshBody,
    handler: async ({ body }) => {
        await (0, auth_1.revokeRefreshToken)(body.refresh_token);
        return { status: 'logged_out' };
    },
});
(0, http_1.route)({
    method: 'post',
    path: '/api/auth/forgot-password',
    tag: 'Auth',
    summary: 'Email a password reset code and link',
    description: 'Answers 200 for an address with no account, so nobody can probe which addresses exist. Answers 502 only when the address exists and the mail really failed.',
    auth: 'public',
    body: forgotBody,
    responses: { '502': 'The address exists but the reset email could not be sent' },
    handler: async ({ body, req }) => {
        (0, ratelimit_1.rateLimit)(`forgot:${body.email}`, 3, 15 * 60_000);
        (0, ratelimit_1.rateLimit)(`forgot-ip:${(0, ratelimit_1.clientIp)(req)}`, 10, 15 * 60_000);
        const user = await (0, db_1.one)(`select id, email, full_name from api.users where lower(email) = $1`, [body.email]);
        if (user) {
            const code = (0, util_1.randomCode)(6);
            const token = (0, util_1.randomToken)(32);
            await (0, db_1.q)(`insert into api.password_resets (user_id, code_hash, token_hash, expires_at) values ($1,$2,$3,$4)`, [user.id, (0, util_1.sha256)(code), (0, util_1.sha256)(token), (0, util_1.addMinutes)(env_1.env.passwordResetTtlMinutes).toISOString()]);
            const mail = (0, mailer_1.passwordResetEmail)({
                name: user.full_name,
                code,
                link: resetLink(token),
                minutes: env_1.env.passwordResetTtlMinutes,
            });
            const delivery = await (0, mailer_1.sendMail)({ to: user.email, ...mail });
            // The address exists and the mail really did not leave. Saying "on the way"
            // here would leave a real person waiting for a code that is not coming, so
            // this is the one case that answers with an error. An address with no
            // account never reaches this line and keeps the generic 200, so the
            // endpoint still does not say whether an address has an account.
            if (!delivery.delivered) {
                throw new util_1.ApiError(502, 'email_delivery_failed', 'The reset email could not be sent right now. Try again in a few minutes.');
            }
        }
        return {
            status: 'reset_email_sent',
            message: 'If that address has an account, a reset code and link are on the way.',
            code_ttl_minutes: env_1.env.passwordResetTtlMinutes,
        };
    },
});
(0, http_1.route)({
    method: 'post',
    path: '/api/auth/reset-password',
    tag: 'Auth',
    summary: 'Set a new password with the reset code or link token',
    auth: 'public',
    body: resetBody,
    responses: { '400': 'Code or token invalid or expired' },
    handler: async ({ body, req }) => {
        (0, ratelimit_1.rateLimit)(`reset:${(0, ratelimit_1.clientIp)(req)}`, 20, 15 * 60_000);
        let reset = null;
        if (body.token) {
            reset = await (0, db_1.one)(`select * from api.password_resets where token_hash = $1 and consumed_at is null`, [(0, util_1.sha256)(body.token)]);
        }
        else if (body.email && body.code) {
            const user = await (0, db_1.one)(`select id from api.users where lower(email) = $1`, [body.email]);
            if (user) {
                reset = await (0, db_1.one)(`select * from api.password_resets where user_id = $1 and consumed_at is null order by created_at desc limit 1`, [user.id]);
                if (reset && (0, util_1.sha256)(body.code) !== reset.code_hash) {
                    const attempts = Number(reset.attempts ?? 0) + 1;
                    await (0, db_1.q)(`update api.password_resets set attempts = $2 where id = $1`, [reset.id, attempts]);
                    if (attempts >= MAX_RESET_ATTEMPTS) {
                        // The code space is a million wide; without a ceiling the endpoint
                        // was a slow but complete brute force against a real account.
                        await (0, db_1.q)(`update api.password_resets set consumed_at = now() where id = $1`, [reset.id]);
                        throw new util_1.ApiError(429, 'too_many_attempts', 'Too many wrong codes. Ask for a new reset email.');
                    }
                    throw (0, util_1.badRequest)('That reset code is not correct.');
                }
            }
        }
        if (!reset)
            throw (0, util_1.badRequest)('Reset code or link is invalid. Ask for a new email.');
        if (new Date(reset.expires_at).getTime() < Date.now())
            throw (0, util_1.badRequest)('That reset code expired. Ask for a new email.');
        const passwordHash = await (0, auth_1.hashPassword)(body.password);
        await (0, db_1.q)(`update api.users set password_hash = $2, updated_at = now() where id = $1`, [reset.user_id, passwordHash]);
        await (0, db_1.q)(`update api.password_resets set consumed_at = now() where id = $1`, [reset.id]);
        await (0, auth_1.revokeAllForUser)(reset.user_id);
        const user = await (0, auth_1.getUserById)(reset.user_id);
        return { status: 'password_changed', user: (0, auth_1.publicUser)(user), message: 'Log in with the new password.' };
    },
});
(0, http_1.route)({
    method: 'get',
    path: '/api/auth/reset-password/confirm',
    tag: 'Auth',
    summary: 'Open the reset link from the email (browser page)',
    description: 'Shows a small form that posts the new password to /api/auth/reset-password with the token.',
    auth: 'public',
    query: zod_1.z.object({ token: zod_1.z.string().min(10) }),
    handler: async ({ query, res }) => {
        const reset = await (0, db_1.one)(`select id, expires_at, consumed_at from api.password_resets where token_hash = $1`, [(0, util_1.sha256)(query.token)]);
        const valid = reset && !reset.consumed_at && new Date(reset.expires_at).getTime() > Date.now();
        res.status(200).send(`<!doctype html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
    <title>New password · ${env_1.env.appName}</title></head>
    <body style="margin:0;font-family:-apple-system,Segoe UI,Roboto,Helvetica,Arial,sans-serif;background:#0f1115;display:flex;min-height:100vh;align-items:center;justify-content:center;padding:20px">
      <div style="max-width:440px;background:#fff;border-radius:16px;padding:28px;width:100%">
        <div style="font-size:12px;letter-spacing:.2em;color:#8a8f98;font-weight:700">${env_1.env.appName}</div>
        <h1 style="font-size:20px;margin:12px 0 6px">Choose a new password</h1>
        ${valid
            ? `<form id="f"><input id="pw" type="password" minlength="8" required placeholder="New password"
               style="width:100%;padding:12px;border:1px solid #dfe3ea;border-radius:10px;font-size:15px;margin:12px 0" />
             <button type="submit" style="width:100%;padding:12px;border:0;border-radius:10px;background:#12151c;color:#fff;font-size:15px">Save password</button>
             <p id="msg" style="font-size:14px;color:#4a5058"></p></form>
             <script>
               document.getElementById('f').addEventListener('submit', async (e) => {
                 e.preventDefault();
                 const msg = document.getElementById('msg');
                 msg.textContent = 'Saving...';
                 const r = await fetch('/api/auth/reset-password', {
                   method: 'POST', headers: { 'Content-Type': 'application/json' },
                   body: JSON.stringify({ token: ${JSON.stringify(query.token)}, password: document.getElementById('pw').value })
                 });
                 const j = await r.json().catch(() => ({}));
                 msg.textContent = r.ok ? 'Password saved. Open the app and log in.' : (j?.error?.message || 'Could not save. Ask for a new link.');
                 if (r.ok) document.getElementById('f').innerHTML = '<p style="color:#12a150;font-size:15px">Password saved. You can close this page.</p>';
               });
             </script>`
            : `<p style="color:#d93f3f;font-size:15px">This link expired or was already used. Ask for a new reset email from the app.</p>`}
      </div></body></html>`);
    },
});
/* ---------------------------- me ---------------------------- */
(0, http_1.route)({
    method: 'get',
    path: '/api/auth/me',
    tag: 'Auth',
    summary: 'The signed-in account, with role-specific extras',
    auth: 'any',
    handler: async ({ user }) => {
        const row = await (0, db_1.one)(`select id, email, role, full_name, phone, avatar_url, status, email_verified_at, created_at from api.users where id = $1`, [
            user.id,
        ]);
        let coach = null;
        let subscription = null;
        if (user.role === 'coach') {
            coach = await (0, db_1.one)(`select * from api.coaches where user_id = $1`, [user.id]);
        }
        if (user.role === 'client') {
            subscription = await (0, db_1.one)(`select s.id, s.status, s.started_at, s.current_period_end, c.user_id as coach_id, u.full_name as coach_name
           from api.subscriptions s
           join api.coaches c on c.user_id = s.coach_id
           join api.users u on u.id = c.user_id
          where s.client_id = $1 and s.status in ('active','past_due')
          order by s.created_at desc limit 1`, [user.id]);
        }
        return { user: row, coach, subscription };
    },
});
(0, http_1.route)({
    method: 'patch',
    path: '/api/auth/me',
    tag: 'Auth',
    summary: 'Update my name, phone or avatar',
    auth: 'any',
    body: updateMeBody,
    handler: async ({ body, user }) => {
        // A field that was not sent keeps what it had; a phone sent as an empty
        // string is cleared rather than stored as a blank, so "no number" has one
        // representation and the app can tell the difference from "not touched".
        const row = await (0, db_1.one)(`update api.users set
         full_name = coalesce($2, full_name),
         phone = case when $3::text is null then phone else nullif($3::text, '') end,
         avatar_url = coalesce($4, avatar_url),
         updated_at = now()
       where id = $1
       returning id, email, role, full_name, phone, avatar_url, status, email_verified_at`, [user.id, body.full_name ?? null, body.phone ?? null, body.avatar_url ?? null]);
        return { user: row };
    },
});
(0, http_1.route)({
    method: 'post',
    path: '/api/auth/change-password',
    tag: 'Auth',
    summary: 'Change my password (signs other devices out)',
    auth: 'any',
    body: changePasswordBody,
    responses: { '401': 'Current password is wrong' },
    handler: async ({ body, user }) => {
        const row = await (0, db_1.one)(`select password_hash from api.users where id = $1`, [user.id]);
        const ok = await (0, auth_1.verifyPassword)(body.current_password, row.password_hash);
        if (!ok)
            throw (0, util_1.unauthorized)('Current password is not correct.');
        await (0, db_1.q)(`update api.users set password_hash = $2, updated_at = now() where id = $1`, [user.id, await (0, auth_1.hashPassword)(body.new_password)]);
        await (0, auth_1.revokeAllForUser)(user.id);
        return { status: 'password_changed', message: 'Log in again on your devices.' };
    },
});
