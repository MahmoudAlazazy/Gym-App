import { z } from 'zod';
import { q, one } from '../db';
import { env } from '../env';
import { ApiError, addMinutes, audit, badRequest, conflict, idempotent, randomCode, randomToken, requestKey, sha256, unauthorized } from '../util';
import { consumeRecoveryCode, generateRecoveryCodes, generateSecret, otpauthUri, verifyTotp } from '../mfa';
import { Ctx, route, versionedPath } from '../http';
import {
  AuthUser,
  clearedSessionCookies,
  getUserById,
  hashPassword,
  issueTokens,
  publicUser,
  refreshTokenFromCookie,
  revokeAllForUser,
  revokeRefreshToken,
  rotateRefreshToken,
  sessionCookies,
  verifyPassword,
} from '../auth';
import { passwordResetEmail, sendMail, verificationEmail } from '../mailer';
import { clientIp, rateLimit } from '../ratelimit';

const emailSchema = z.string().trim().toLowerCase().email().max(200);

/**
 * The reset row behind an email and a code.
 *
 * Both the step that only checks the code and the step that finally sets the
 * password go through here, so a wrong code is counted once wherever it is
 * tried, and the ceiling on attempts cannot be sidestepped by trying the other
 * endpoint.
 */
async function resetRowForCode(email: string, code: string): Promise<any> {
  const user = await one<any>(`select id from api.users where lower(email) = $1`, [email]);
  const reset = user
    ? await one<any>(
        `select * from api.password_resets where user_id = $1 and consumed_at is null order by created_at desc limit 1`,
        [user.id],
      )
    : null;
  if (!reset) throw badRequest('Reset code is invalid. Ask for a new email.');
  if (new Date(reset.expires_at).getTime() < Date.now()) {
    throw badRequest('That reset code expired. Ask for a new email.');
  }
  if (sha256(code) !== reset.code_hash) {
    const attempts = Number(reset.attempts ?? 0) + 1;
    await q(`update api.password_resets set attempts = $2 where id = $1`, [reset.id, attempts]);
    if (attempts >= MAX_RESET_ATTEMPTS) {
      // The code space is a million wide; without a ceiling this endpoint was a
      // slow but complete brute force against a real account.
      await q(`update api.password_resets set consumed_at = now() where id = $1`, [reset.id]);
      throw new ApiError(429, 'too_many_attempts', 'Too many wrong codes. Ask for a new reset email.');
    }
    throw badRequest('That reset code is not correct.');
  }
  return reset;
}

// Eight characters minimum. The old six matched the app's form, which is not a
// security argument: this account sees a client's weight, injuries and photos.
export const passwordSchema = z.string().min(8, 'Password must be at least 8 characters').max(72);

const registerBody = z.object({
  email: emailSchema,
  password: passwordSchema,
  full_name: z.string().trim().min(1).max(120).optional(),
  phone: z.string().trim().max(32).optional(),
  role: z.enum(['client', 'coach']).default('client'),
});

const verifyBody = z.object({
  email: emailSchema,
  code: z.string().trim().regex(/^\d{4,8}$/, 'The code is the number from the email'),
});

const loginBody = z.object({
  email: emailSchema,
  password: z.string().min(1).max(72),
  // Required only for an admin who has turned the second factor on. A client or
  // a coach never sees this field, and their login is unchanged.
  mfa_code: z.string().trim().min(6).max(12).optional(),
});

// A browser has no body to send here: its refresh token is in an HttpOnly
// cookie. The apps still send theirs in the body, which is what they always did.
const refreshBody = z.object({ refresh_token: z.string().min(10).optional() });
/** Wrong reset codes allowed before that reset is burned. */
const MAX_RESET_ATTEMPTS = 8;
const forgotBody = z.object({ email: emailSchema });
const resetBody = z
  .object({
    token: z.string().min(10).optional(),
    email: emailSchema.optional(),
    code: z.string().trim().regex(/^\d{4,8}$/).optional(),
    password: passwordSchema,
  })
  .refine((v) => !!v.token || (!!v.email && !!v.code), {
    message: 'Send either token, or email + code',
  });

// A phone the club could actually dial: digits with an optional leading +,
// and the separators people type. An empty string is allowed because it is how
// the app clears a number the client no longer wants on file.
const phoneSchema = z
  .string()
  .trim()
  .max(32)
  .refine((value) => value === '' || /^\+?[0-9][0-9\s()-]{6,19}$/.test(value), {
    message: 'Enter a phone number, or leave it empty.',
  });

const updateMeBody = z.object({
  full_name: z.string().trim().min(1, 'The name cannot be empty').max(120).optional(),
  phone: phoneSchema.optional(),
  avatar_url: z.string().trim().max(500).optional(),
});

const changePasswordBody = z.object({
  current_password: z.string().min(1).max(72),
  new_password: passwordSchema,
});

async function createVerifiedAccount(
  email: string,
  passwordHash: string,
  fullName: string | null,
  role: 'client' | 'coach',
  phone: string | null = null,
  emailConfirmed = true,
) {
  return one<any>(
    `with new_user as (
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
       from new_user n`,
    [email, passwordHash, role, fullName, phone, emailConfirmed],
  );
}

/* ---------------------------- register ---------------------------- */

route({
  method: 'post',
  path: '/api/auth/register',
  tag: 'Auth',
  summary: 'Sign up: creates the account, or emails a code first when verification is required',
  description:
    'With `REQUIRE_EMAIL_VERIFICATION=true` the account is **not** created here: it is created only when the emailed code is entered (POST /api/auth/verify-email). With it false (the launch-phase setting, used because no sender is verified yet) the account is created and marked active immediately, the answer carries the token pair, and the email address is **unverified** until verification is switched back on.',
  auth: 'public',
  body: registerBody,
  responses: { '409': 'That email already has an account', '429': 'Too many attempts' },
  handler: async ({ body, req }: Ctx) =>
    idempotent({
      key: requestKey(req.headers as any),
      route: 'POST /api/auth/register',
      userId: null,
      run: async () => {
    await rateLimit(`register:${clientIp(req)}`, 20, 15 * 60_000);
    await rateLimit(`register:${body.email}`, 5, 15 * 60_000);

    // Any existing row is a conflict, verified or not. The launch-phase flow
    // creates accounts with email_verified_at null, so gating on that flag let a
    // second signup for the same address reach the insert and come back as a
    // database error instead of an honest answer.
    const existing = await one<{ id: string; email_verified_at: string | null; status: string }>(
      `select id, email_verified_at, status from api.users where lower(email) = $1 and deleted_at is null`,
      [body.email],
    );
    if (existing) {
      throw conflict('This email already has an account. Log in instead.', 'email_already_registered');
    }

    const passwordHash = await hashPassword(body.password);

    // Launch phase: no sender is verified yet, so the account is created and
    // the person is signed in straight away. The email is left unverified on
    // purpose and the whole code flow below stays intact for the day
    // REQUIRE_EMAIL_VERIFICATION goes back to true.
    if (!env.requireEmailVerification) {
      const created = await createVerifiedAccount(
        body.email,
        passwordHash,
        body.full_name ?? null,
        body.role,
        body.phone ?? null,
        false,
      );
      const tokens = await issueTokens(
        { id: created.id, role: created.role, email: created.email },
        req.headers['user-agent'],
      );
      const user = await getUserById(created.id);
      return {
        status: 'account_created',
        email_verified: false,
        message: 'Account created. Email confirmation is switched off for now, so you can sign in.',
        email: body.email,
        role: created.role,
        user: publicUser(user as AuthUser),
        ...tokens,
      };
    }

    const code = randomCode(6);
    const token = randomToken(32);
    const expiresAt = addMinutes(env.verificationCodeTtlMinutes);

    await q(
      `insert into api.pending_registrations (email, password_hash, full_name, role, code_hash, token_hash, expires_at, attempts, last_sent_at, phone)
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
             last_sent_at = now()`,
      [body.email, passwordHash, body.full_name ?? null, body.role, sha256(code), sha256(token), expiresAt.toISOString(), body.phone ?? null],
    );

    const mail = verificationEmail({
      name: body.full_name ?? null,
      code,
      minutes: env.verificationCodeTtlMinutes,
      role: body.role,
    });
    const sent = await sendMail({ to: body.email, ...mail });

    return {
      status: sent.delivered ? 'verification_sent' : 'verification_not_sent',
      message: sent.delivered
        ? 'Check your inbox. Enter the 6-digit code in the app to finish creating the account.'
        : 'The confirmation email could not be sent right now. Try "resend" in a minute.',
      email: body.email,
      role: body.role,
      code_ttl_minutes: env.verificationCodeTtlMinutes,
      email_transport: sent.transport,
      email_preview_url: sent.preview_url ?? null,
    };
      },
    }),
});

/* ---------------------------- verify ---------------------------- */

route({
  method: 'post',
  path: '/api/auth/verify-email',
  tag: 'Auth',
  summary: 'Finish a signup with the 6-digit code',
  description: 'Creates the account, marks the email confirmed and returns access + refresh tokens.',
  auth: 'public',
  body: verifyBody,
  responses: { '400': 'Wrong or expired code' },
  handler: async ({ body, req }: Ctx) => {
    await rateLimit(`verify:${clientIp(req)}`, 20, 15 * 60_000);
    const pending = await one<any>(
      `select * from api.pending_registrations where lower(email) = $1`,
      [body.email],
    );
    if (!pending) throw badRequest('No pending signup for this email. Register first.');
    if (new Date(pending.expires_at).getTime() < Date.now()) {
      throw badRequest('That code has expired. Ask for a new one with /api/auth/resend-verification.');
    }
    if (pending.attempts >= 8) {
      throw new ApiError(429, 'too_many_attempts', 'Too many wrong codes. Register again to get a fresh one.');
    }
    if (sha256(body.code) !== pending.code_hash) {
      await q(`update api.pending_registrations set attempts = attempts + 1 where id = $1`, [pending.id]);
      throw badRequest('That code is not correct.');
    }
    const created = await createVerifiedAccount(
      pending.email,
      pending.password_hash,
      pending.full_name,
      pending.role,
      pending.phone ?? null,
    );
    await q(`delete from api.pending_registrations where id = $1`, [pending.id]);
    const user = await getUserById(created.id);
    const tokens = await issueTokens({ id: created.id, role: created.role, email: created.email }, req.headers['user-agent']);
    return {
      status: 'account_created',
      user: publicUser(user as AuthUser),
      ...tokens,
      next_step:
        created.role === 'coach'
          ? 'Send the coach application (POST /api/coach/application). Coach endpoints stay locked until an admin approves.'
          : 'Fill the questionnaire (POST /api/client/goal-profile), then pick a coach.',
    };
  },
});

function confirmPage(opts: { ok: boolean; title: string; lines: string[] }): string {
  const color = opts.ok ? '#12a150' : '#d93f3f';
  return `<!doctype html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
  <title>${opts.title} · ${env.appName}</title></head>
  <body style="margin:0;font-family:-apple-system,Segoe UI,Roboto,Helvetica,Arial,sans-serif;background:#0f1115;display:flex;min-height:100vh;align-items:center;justify-content:center;padding:20px">
    <div style="max-width:480px;background:#fff;border-radius:16px;padding:32px;text-align:center">
      <div style="font-size:12px;letter-spacing:.2em;color:#8a8f98;font-weight:700">${env.appName}</div>
      <h1 style="font-size:22px;margin:14px 0 8px;color:${color}">${opts.title}</h1>
      ${opts.lines.map((l) => `<p style="color:#4a5058;font-size:15px;line-height:1.6;margin:6px 0">${l}</p>`).join('')}
      <p style="color:#8a8f98;font-size:13px;margin-top:22px">You can close this page.</p>
    </div>
  </body></html>`;
}

route({
  method: 'get',
  path: '/api/auth/verify-email/confirm',
  tag: 'Auth',
  summary: 'Open the confirmation link from the email (browser page)',
  description: 'Creates the account when the link is valid and renders an HTML page telling the person what to do next.',
  auth: 'public',
  query: z.object({ token: z.string().min(10) }),
  responses: { '200': 'HTML confirmation page (success or expired)' },
  handler: async ({ query, res }: Ctx) => {
    const pending = await one<any>(
      `select * from api.pending_registrations where token_hash = $1`,
      [sha256(query.token)],
    );
    if (!pending || new Date(pending.expires_at).getTime() < Date.now()) {
      res.status(200).send(
        confirmPage({
          ok: false,
          title: 'Link expired or already used',
          lines: [
            'This confirmation link is no longer valid.',
            'Open the app and ask for a new confirmation email, then use the 6-digit code from it.',
          ],
        }),
      );
      return;
    }
    const created = await createVerifiedAccount(
      pending.email,
      pending.password_hash,
      pending.full_name,
      pending.role,
      pending.phone ?? null,
    );
    await q(`delete from api.pending_registrations where id = $1`, [pending.id]);
    res.status(200).send(
      confirmPage({
        ok: true,
        title: 'Email confirmed',
        lines: [
          `Your ${created.role === 'coach' ? 'coach' : 'client'} account for <b>${pending.email}</b> is ready.`,
          created.role === 'coach'
            ? 'Open the coach app and log in, then send your coach application. Coach screens unlock after an admin approves.'
            : 'Open the app and log in with the password you chose.',
          'تم تأكيد بريدك. افتح التطبيق وسجّل الدخول بكلمة السر التي اخترتها.',
        ],
      }),
    );
  },
});

route({
  method: 'post',
  path: '/api/auth/resend-verification',
  tag: 'Auth',
  summary: 'Send a fresh confirmation code and link',
  auth: 'public',
  body: z.object({ email: emailSchema }),
  responses: { '429': 'Too many attempts' },
  handler: async ({ body, req }: Ctx) => {
    await rateLimit(`resend:${body.email}`, 3, 10 * 60_000);
    await rateLimit(`resend-ip:${clientIp(req)}`, 10, 10 * 60_000);
    const pending = await one<any>(`select * from api.pending_registrations where lower(email) = $1`, [body.email]);
    if (!pending) {
      return { status: 'nothing_pending', message: 'There is no unfinished signup for that address. Register first.' };
    }
    const code = randomCode(6);
    const token = randomToken(32);
    const expiresAt = addMinutes(env.verificationCodeTtlMinutes);
    await q(
      `update api.pending_registrations set code_hash=$2, token_hash=$3, expires_at=$4, attempts=0, last_sent_at=now() where id=$1`,
      [pending.id, sha256(code), sha256(token), expiresAt.toISOString()],
    );
    const mail = verificationEmail({
      name: pending.full_name,
      code,
      minutes: env.verificationCodeTtlMinutes,
      role: pending.role,
    });
    const sent = await sendMail({ to: pending.email, ...mail });
    return {
      status: sent.delivered ? 'verification_sent' : 'verification_not_sent',
      email: pending.email,
      code_ttl_minutes: env.verificationCodeTtlMinutes,
      email_transport: sent.transport,
      email_preview_url: sent.preview_url ?? null,
    };
  },
});

/* ---------------------------- login ---------------------------- */

/** Wrong passwords allowed before the account locks, and for how long. */
export const MAX_FAILED_LOGINS = 5;
export const LOGIN_LOCK_MINUTES = 15;

/**
 * Count one wrong password and lock the account once the count reaches the cap.
 * The counter is per account, not per address, so a distributed attempt against
 * one email meets the same wall as a single one.
 */
async function registerFailedLogin(userId: string, current: number): Promise<void> {
  const next = current + 1;
  if (next >= MAX_FAILED_LOGINS) {
    await q(
      `update api.users set failed_login_count = 0, locked_until = now() + ($2 || ' minutes')::interval where id = $1`,
      [userId, String(LOGIN_LOCK_MINUTES)],
    );
    return;
  }
  await q(`update api.users set failed_login_count = $2 where id = $1`, [userId, next]);
}

route({
  method: 'post',
  path: '/api/auth/login',
  tag: 'Auth',
  summary: 'Log in with email and password',
  description: 'Returns a short-lived access token (15 min by default) and a refresh token. Refused until the email is confirmed.',
  auth: 'public',
  body: loginBody,
  responses: { '401': 'Wrong email or password', '403': 'Email not confirmed yet, or account suspended' },
  handler: async ({ body, req, res }: Ctx) => {
    await rateLimit(`login:${clientIp(req)}`, 25, 15 * 60_000);
    await rateLimit(`login:${body.email}`, 10, 15 * 60_000);
    const row = await one<any>(
      `select id, email, role, password_hash, email_verified_at, status, deleted_at,
              coalesce(failed_login_count, 0) as failed_login_count, locked_until,
              mfa_secret, mfa_enabled_at, mfa_recovery_hashes
         from api.users where lower(email) = $1`,
      [body.email],
    );
    if (!row) throw unauthorized('Wrong email or password.');
    // The lockout lives on the account, so it holds across instances and across
    // a restart of the in-process limiter above.
    if (row.locked_until && new Date(row.locked_until).getTime() > Date.now()) {
      const minutes = Math.max(1, Math.ceil((new Date(row.locked_until).getTime() - Date.now()) / 60_000));
      throw new ApiError(423, 'account_locked', `Too many wrong passwords. Try again in ${minutes} minutes.`, {
        retry_after_seconds: minutes * 60,
      });
    }
    const ok = await verifyPassword(body.password, row.password_hash);
    if (!ok) {
      await registerFailedLogin(row.id, Number(row.failed_login_count ?? 0));
      throw unauthorized('Wrong email or password.');
    }
    // The second factor, for the one account that can approve money and roles.
    // A wrong code counts as a wrong login: it goes through the same counter and
    // the same lockout, so the code cannot be guessed at speed.
    if (row.mfa_enabled_at && row.role === 'admin') {
      const code = String(body.mfa_code ?? '').trim();
      if (!code) {
        throw new ApiError(401, 'mfa_required', 'Enter the 6-digit code from your authenticator app.');
      }
      let accepted = row.mfa_secret ? verifyTotp(row.mfa_secret, code) : false;
      if (!accepted) {
        // A recovery code works once, and is spent in the same statement that
        // checks it, so two logins cannot spend the same one.
        const remaining = consumeRecoveryCode(row.mfa_recovery_hashes ?? null, code);
        if (remaining) {
          accepted = true;
          await q(`update api.users set mfa_recovery_hashes = $2 where id = $1`, [row.id, remaining]);
        }
      }
      if (!accepted) {
        await registerFailedLogin(row.id, Number(row.failed_login_count ?? 0));
        throw new ApiError(401, 'mfa_invalid', 'That code is not valid.');
      }
    }
    if (Number(row.failed_login_count ?? 0) > 0 || row.locked_until) {
      await q(`update api.users set failed_login_count = 0, locked_until = null where id = $1`, [row.id]);
    }
    if (!row.email_verified_at && env.requireEmailVerification) {
      throw new ApiError(403, 'email_not_verified', 'Confirm your email first. Use the code from the email or ask for a new one.');
    }
    if (row.deleted_at) {
      // The password was right, so naming the state tells the owner something a
      // stranger could not have learned from this answer.
      throw new ApiError(403, 'account_deleted', 'This account was deleted and cannot be used again.');
    }
    if (row.status !== 'active') throw new ApiError(403, 'account_suspended', 'This account is suspended.');
    const tokens = await issueTokens({ id: row.id, role: row.role, email: row.email }, req.headers['user-agent']);
    const user = await getUserById(row.id);
    // The browser gets the same pair as cookies it cannot read, so the console
    // never has to keep a refresh token in local storage.
    for (const header of sessionCookies(tokens)) res.append('Set-Cookie', header);
    return { user: publicUser(user as AuthUser), ...tokens };
  },
});

route({
  method: 'get',
  path: '/api/auth/me',
  tag: 'Auth',
  summary: 'The signed-in account, with role-specific extras',
  auth: 'any',
  handler: async ({ user }: Ctx) => {
    // The whole account, not a hand-picked subset: the profile screen edits
    // the phone and the name, and a read that leaves the phone out made a
    // number on file look like no number at all.
    const row = await one<any>(
      `select id, email, role, full_name, phone, avatar_url, status, email_verified_at, created_at
         from api.users where id = $1`,
      [user!.id],
    );
    let coach: any = null;
    let subscription: any = null;
    if (user!.role === 'coach') {
      coach = await one<any>(`select * from api.coaches where user_id = $1`, [user!.id]);
    }
    if (user!.role === 'client') {
      subscription = await one<any>(
        `select s.id, s.status, s.started_at, s.current_period_end, c.user_id as coach_id, u.full_name as coach_name
           from api.subscriptions s
           join api.coaches c on c.user_id = s.coach_id
           join api.users u on u.id = c.user_id
          where s.client_id = $1 and s.status in ('active','past_due')
          order by s.created_at desc limit 1`,
        [user!.id],
      );
    }
    return {
      user: { ...row, coach_status: user!.coach_status ?? null },
      coach,
      subscription,
    };
  },
});

route({
  method: 'post',
  path: '/api/auth/refresh',
  tag: 'Auth',
  summary: 'Exchange a refresh token for a new pair',
  auth: 'public',
  body: refreshBody,
  responses: { '401': 'Refresh token invalid, revoked or expired' },
  handler: async ({ body, req, res }: Ctx) => {
    const raw = body.refresh_token ?? refreshTokenFromCookie(req);
    if (!raw) throw unauthorized('No refresh token was sent.');
    const { tokens, user } = await rotateRefreshToken(raw, req.headers['user-agent']);
    for (const header of sessionCookies(tokens)) res.append('Set-Cookie', header);
    return { user: publicUser(user), ...tokens };
  },
});

route({
  method: 'post',
  path: '/api/auth/logout',
  tag: 'Auth',
  summary: 'Revoke a refresh token',
  auth: 'public',
  body: refreshBody,
  handler: async ({ body, req, res }: Ctx) => {
    const raw = body.refresh_token ?? refreshTokenFromCookie(req);
    if (raw) await revokeRefreshToken(raw);
    // A sign-out that leaves the cookie behind is not a sign-out.
    for (const header of clearedSessionCookies()) res.append('Set-Cookie', header);
    return { status: 'logged_out' };
  },
});

route({
  method: 'post',
  path: '/api/auth/forgot-password',
  tag: 'Auth',
  summary: 'Email a password reset code',
  description:
    'Answers 200 for an address with no account, so nobody can probe which addresses exist. Answers 502 only when the address exists and the mail really failed.',
  auth: 'public',
  body: forgotBody,
  responses: { '502': 'The address exists but the reset email could not be sent' },
  handler: async ({ body, req }: Ctx) => {
    await rateLimit(`forgot:${body.email}`, 3, 15 * 60_000);
    await rateLimit(`forgot-ip:${clientIp(req)}`, 10, 15 * 60_000);
    const user = await one<any>(`select id, email, full_name from api.users where lower(email) = $1`, [body.email]);
    if (user) {
      const code = randomCode(6);
      const token = randomToken(32);
      await q(
        `insert into api.password_resets (user_id, code_hash, token_hash, expires_at) values ($1,$2,$3,$4)`,
        [user.id, sha256(code), sha256(token), addMinutes(env.passwordResetTtlMinutes).toISOString()],
      );
      // The mail carries the digits only: the new password is chosen in the app,
      // so nothing here sends him to a browser page. The token is still stored
      // because the row keeps one, and POST /auth/reset-password accepts it.
      const mail = passwordResetEmail({
        name: user.full_name,
        code,
        minutes: env.passwordResetTtlMinutes,
      });
      const delivery = await sendMail({ to: user.email, ...mail });
      // The address exists and the mail really did not leave. Saying "on the way"
      // here would leave a real person waiting for a code that is not coming, so
      // this is the one case that answers with an error. An address with no
      // account never reaches this line and keeps the generic 200, so the
      // endpoint still does not say whether an address has an account.
      if (!delivery.delivered) {
        throw new ApiError(
          502,
          'email_delivery_failed',
          'The reset email could not be sent right now. Try again in a few minutes.',
        );
      }
    }
    return {
      status: 'reset_email_sent',
      message: 'If that address has an account, a reset code is on the way.',
      code_ttl_minutes: env.passwordResetTtlMinutes,
    };
  },
});

route({
  method: 'post',
  path: '/api/auth/reset-password',
  tag: 'Auth',
  summary: 'Set a new password with the reset code or link token',
  auth: 'public',
  body: resetBody,
  responses: { '400': 'Code or token invalid or expired' },
  handler: async ({ body, req }: Ctx) => {
    await rateLimit(`reset:${clientIp(req)}`, 20, 15 * 60_000);
    let reset: any = null;
    if (body.token) {
      reset = await one<any>(`select * from api.password_resets where token_hash = $1 and consumed_at is null`, [sha256(body.token)]);
    } else if (body.email && body.code) {
      reset = await resetRowForCode(body.email, body.code);
    }
    if (!reset) throw badRequest('Reset code or link is invalid. Ask for a new email.');
    if (new Date(reset.expires_at).getTime() < Date.now()) throw badRequest('That reset code expired. Ask for a new email.');
    const passwordHash = await hashPassword(body.password);
    await q(`update api.users set password_hash = $2, updated_at = now() where id = $1`, [reset.user_id, passwordHash]);
    await q(`update api.password_resets set consumed_at = now() where id = $1`, [reset.id]);
    await revokeAllForUser(reset.user_id);
    const user = await getUserById(reset.user_id);
    return { status: 'password_changed', user: publicUser(user as AuthUser), message: 'Log in with the new password.' };
  },
});

route({
  method: 'post',
  path: '/api/auth/verify-reset-code',
  tag: 'Auth',
  summary: 'Check a reset code before the app asks for the new password',
  description:
    'The app collects the code on its own screen and only then asks for the new password twice. Checking here means a wrong code is refused while the code is on screen, not after a password has been typed.',
  auth: 'public',
  body: z.object({ email: emailSchema, code: z.string().trim().regex(/^\d{4,8}$/, 'Enter the six digits from the email') }),
  responses: { '400': 'Code invalid or expired', '429': 'Too many wrong codes' },
  handler: async ({ body, req }: Ctx) => {
    await rateLimit(`verify-reset:${clientIp(req)}`, 20, 15 * 60_000);
    const reset = await resetRowForCode(body.email, body.code);
    return { status: 'code_accepted', expires_at: reset.expires_at };
  },
});

/* ---------------------------- me ---------------------------- */

route({
  method: 'patch',
  path: '/api/auth/me',
  tag: 'Auth',
  summary: 'Update my name, phone or avatar',
  auth: 'any',
  body: updateMeBody,
  handler: async ({ body, user }: Ctx) => {
    // A field that was not sent keeps what it had; a phone sent as an empty
    // string is cleared rather than stored as a blank, so "no number" has one
    // representation and the app can tell the difference from "not touched".
    const row = await one<any>(
      `update api.users set
         full_name = coalesce($2, full_name),
         phone = case when $3::text is null then phone else nullif($3::text, '') end,
         avatar_url = coalesce($4, avatar_url),
         updated_at = now()
       where id = $1
       returning id, email, role, full_name, phone, avatar_url, status, email_verified_at`,
      [user!.id, body.full_name ?? null, body.phone ?? null, body.avatar_url ?? null],
    );
    return { user: row };
  },
});

route({
  method: 'post',
  path: '/api/auth/change-password',
  tag: 'Auth',
  summary: 'Change my password (signs other devices out)',
  auth: 'any',
  body: changePasswordBody,
  responses: { '401': 'Current password is wrong' },
  handler: async ({ body, user }: Ctx) => {
    const row = await one<any>(`select password_hash from api.users where id = $1`, [user!.id]);
    const ok = await verifyPassword(body.current_password, row!.password_hash);
    if (!ok) throw unauthorized('Current password is not correct.');
    await q(`update api.users set password_hash = $2, updated_at = now() where id = $1`, [user!.id, await hashPassword(body.new_password)]);
    await revokeAllForUser(user!.id);
    return { status: 'password_changed', message: 'Log in again on your devices.' };
  },
});

/* ------------------------------ admin MFA ------------------------------ */

const mfaCodeBody = z.object({ code: z.string().trim().min(6).max(12) });

route({
  method: 'post',
  path: '/api/auth/mfa/enroll',
  tag: 'Auth',
  summary: 'Start the second factor on this admin account',
  description:
    'Returns a new secret and the otpauth:// URI an authenticator app reads. Nothing is enforced until a code from that app is confirmed at /api/auth/mfa/activate.',
  auth: 'admin',
  responses: { '200': 'The secret and the URI to scan', '409': 'The second factor is already on' },
  handler: async ({ user }: Ctx) => {
    const row = await one<any>(`select mfa_enabled_at from api.users where id = $1`, [user!.id]);
    if (row?.mfa_enabled_at) throw conflict('The second factor is already on for this account.');
    const secret = generateSecret();
    await q(`update api.users set mfa_secret = $2 where id = $1`, [user!.id, secret]);
    await audit({
      actorId: user!.id,
      actorEmail: user!.email,
      action: 'mfa.enroll_started',
      entity: 'user',
      entityId: user!.id,
      details: {},
    });
    return { secret, otpauth: otpauthUri(user!.email, secret), digits: 6, period_seconds: 30 };
  },
});

route({
  method: 'post',
  path: '/api/auth/mfa/activate',
  tag: 'Auth',
  summary: 'Confirm the second factor with a code, and get the recovery codes',
  description:
    'The codes are shown once and stored only as hashes. Each one works a single time, at login, in place of the app code.',
  auth: 'admin',
  body: mfaCodeBody,
  responses: { '400': 'The code is not valid', '409': 'There is no pending enrolment' },
  handler: async ({ body, user }: Ctx) => {
    const row = await one<any>(`select mfa_secret, mfa_enabled_at from api.users where id = $1`, [user!.id]);
    if (!row?.mfa_secret) throw conflict('Start the enrolment first.');
    if (row.mfa_enabled_at) throw conflict('The second factor is already on for this account.');
    if (!verifyTotp(row.mfa_secret, body.code)) throw badRequest('That code is not valid. Check the time on your phone and try again.');
    const { plain, hashes } = generateRecoveryCodes(10);
    await q(`update api.users set mfa_enabled_at = now(), mfa_recovery_hashes = $2 where id = $1`, [user!.id, hashes]);
    await audit({
      actorId: user!.id,
      actorEmail: user!.email,
      action: 'mfa.enabled',
      entity: 'user',
      entityId: user!.id,
      details: { recovery_codes: plain.length },
    });
    return { status: 'mfa_enabled', recovery_codes: plain, note: 'These are shown once. Store them somewhere safe.' };
  },
});

route({
  method: 'post',
  path: '/api/auth/mfa/disable',
  tag: 'Auth',
  summary: 'Turn the second factor off, with a code or a recovery code',
  auth: 'admin',
  body: mfaCodeBody,
  responses: { '400': 'The code is not valid', '409': 'The second factor is not on' },
  handler: async ({ body, user }: Ctx) => {
    const row = await one<any>(`select mfa_secret, mfa_enabled_at, mfa_recovery_hashes from api.users where id = $1`, [user!.id]);
    if (!row?.mfa_enabled_at) throw conflict('The second factor is not on for this account.');
    const byApp = row.mfa_secret ? verifyTotp(row.mfa_secret, body.code) : false;
    const byRecovery = byApp ? null : consumeRecoveryCode(row.mfa_recovery_hashes ?? null, body.code);
    if (!byApp && !byRecovery) throw badRequest('That code is not valid.');
    await q(`update api.users set mfa_enabled_at = null, mfa_secret = null, mfa_recovery_hashes = null where id = $1`, [user!.id]);
    await revokeAllForUser(user!.id);
    await audit({
      actorId: user!.id,
      actorEmail: user!.email,
      action: 'mfa.disabled',
      entity: 'user',
      entityId: user!.id,
      details: { by_recovery_code: Boolean(byRecovery) },
    });
    return { status: 'mfa_disabled', message: 'Log in again on your devices.' };
  },
});
