import { z } from 'zod';
import { one, q } from '../db';
import { ApiError, audit, badRequest } from '../util';
import { Ctx, route } from '../http';
import { revokeAllForUser, verifyPassword } from '../auth';

/// Deleting an account, for a client and a coach alike: one path, one body, the
/// same answer.
///
/// The row stays and `deleted_at` is set, because the email and the phone have to
/// stay bound to this account and the history that names it has to keep naming
/// something. Every session ends at the same moment: the refresh tokens are
/// revoked and the token version is bumped, so an access token already in the
/// app stops working on its next request rather than at its own expiry.
///
/// A coach who still has clients on a live subscription is refused. Closing
/// those subscriptions would take paid time away from people who did nothing,
/// so the coach has to hand the clients over first (the admin can move them),
/// and then the account goes.
route({
  method: 'delete',
  path: '/api/account',
  tag: 'Auth',
  summary: 'Delete my account',
  description:
    'Works for a client or a coach. The password confirms the request. The account is soft deleted: it can no longer sign in, its sessions end immediately, and it disappears from every list and search. A coach who still has active clients is refused until those clients are moved.',
  auth: 'any',
  body: z.object({ password: z.string().min(1).max(200) }),
  responses: {
    '400': 'This account has no password to confirm with',
    '401': 'Wrong password',
    '409': 'A coach with active clients, or an account that is already deleted',
  },
  handler: async ({ body, user }: Ctx) => {
    const row = await one<any>(
      `select id, email, role, password_hash from api.users where id = $1 and deleted_at is null`,
      [user!.id],
    );
    if (!row) throw new ApiError(409, 'already_deleted', 'This account is already deleted.');
    // An account created through Google has no password, so there is nothing to
    // confirm against. Say that plainly instead of refusing as a wrong password.
    if (!row.password_hash) {
      throw badRequest(
        'This account signs in with Google and has no password. Set a password first, then delete the account.',
      );
    }
    const ok = await verifyPassword(body.password, row.password_hash);
    if (!ok) throw new ApiError(401, 'wrong_password', 'That password is not this account\'s password.');

    if (row.role === 'coach') {
      const active = await one<{ count: string }>(
        `select count(*)::text as count
           from api.subscriptions s join api.users u on u.id = s.client_id
          where s.coach_id = $1 and s.status in ('active','past_due') and u.deleted_at is null`,
        [user!.id],
      );
      const count = Number(active?.count ?? 0);
      if (count > 0) {
        throw new ApiError(
          409,
          'coach_has_active_clients',
          `You still have ${count} client${count === 1 ? '' : 's'} on an active subscription. Ask the admin to move them to another coach, then delete your account.`,
          { active_clients: count },
        );
      }
    }

    await q(`update api.users set deleted_at = now(), updated_at = now() where id = $1`, [user!.id]);
    await revokeAllForUser(user!.id);
    await audit({
      actorId: user!.id,
      actorEmail: user!.email,
      action: 'account.delete',
      entity: 'user',
      entityId: user!.id,
      details: { role: row.role },
    });
    return { deleted: true };
  },
});
