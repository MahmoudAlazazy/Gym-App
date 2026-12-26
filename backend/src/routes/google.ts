import { z } from 'zod';
import { OAuth2Client } from 'google-auth-library';
import { one, q } from '../db';
import { env } from '../env';
import { ApiError, badRequest } from '../util';
import { Ctx, route } from '../http';
import { getUserById, issueTokens, publicUser, AuthUser } from '../auth';
import { clientIp, rateLimit } from '../ratelimit';

const googleClient = new OAuth2Client();

const googleBody = z.object({
  id_token: z.string().min(20),
  role: z.enum(['client', 'coach']).default('client'),
  full_name: z.string().trim().min(1).max(120).optional(),
});

route({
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
  handler: async ({ body, req }: Ctx) => {
    await rateLimit(`google:${clientIp(req)}`, 30, 15 * 60_000);
    if (!env.googleClientIds.length) {
      throw new ApiError(
        503,
        'google_signin_not_configured',
        'Google sign-in is not switched on yet: the server has no GOOGLE_CLIENT_IDS. Use email + password for now.',
      );
    }
    let payload: any;
    try {
      const ticket = await googleClient.verifyIdToken({ idToken: body.id_token, audience: env.googleClientIds });
      payload = ticket.getPayload();
    } catch (err: any) {
      throw new ApiError(401, 'invalid_google_token', 'Google could not verify that sign-in token. Sign in again.', {
        reason: err?.message ?? null,
      });
    }
    if (!payload?.email) throw new ApiError(401, 'invalid_google_token', 'The Google token carries no email address.');
    if (payload.email_verified === false) {
      throw new ApiError(401, 'google_email_unverified', 'Google reports that email as unverified.');
    }
    const email = String(payload.email).toLowerCase();
    const existing = await one<any>(
      `select id, role, status, deleted_at from api.users where lower(email) = $1`,
      [email],
    );

    let created = false;
    let userId: string;
    if (existing) {
      // A soft-deleted row keeps status='active', so without this check Google
      // sign-in quietly brought a deleted account back to life.
      if (existing.deleted_at) {
        throw new ApiError(403, 'account_deleted', 'This account was deleted and cannot be used again.');
      }
      if (existing.status !== 'active') throw new ApiError(403, 'account_suspended', 'This account is suspended.');
      userId = existing.id;
      await q(
        `update api.users set email_verified_at = coalesce(email_verified_at, now()),
            avatar_url = coalesce(avatar_url, $2), full_name = coalesce(full_name, $3), updated_at = now()
          where id = $1`,
        [userId, payload.picture ?? null, body.full_name ?? payload.name ?? null],
      );
    } else {
      const row = await one<any>(
        `with new_user as (
           insert into api.users (email, password_hash, role, full_name, avatar_url, email_verified_at)
           values ($1, null, $2, $3, $4, now())
           returning id, role
         ), coach_row as (
           insert into api.coaches (user_id, approval_status)
           select id, 'pending' from new_user where role = 'coach'
           returning user_id
         )
         select id from new_user`,
        [email, body.role, body.full_name ?? payload.name ?? null, payload.picture ?? null],
      );
      userId = row!.id;
      created = true;
    }
    const user = await getUserById(userId);
    const tokens = await issueTokens({ id: userId, role: user!.role, email }, req.headers['user-agent']);
    return {
      status: created ? 'account_created' : 'signed_in',
      is_new_user: created,
      user: publicUser(user as AuthUser),
      ...tokens,
      next_step:
        user!.role === 'coach'
          ? created
            ? 'Send the coach application (POST /api/coach/application). Coach endpoints unlock after an admin approves.'
            : 'Coach account ready.'
          : created
          ? 'Fill the questionnaire (POST /api/client/goal-profile), then pick a coach.'
          : 'Welcome back.',
    };
  },
});
