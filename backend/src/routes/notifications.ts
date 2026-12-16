import { z } from 'zod';
import { one, q } from '../db';
import { list, notFound, pagination } from '../util';
import { Ctx, route } from '../http';

route({
  method: 'get',
  path: '/api/notifications',
  tag: 'Notifications',
  summary: 'My notifications',
  auth: 'any',
  query: z.object({
    unread_only: z.enum(['true', 'false']).default('false'),
    page: z.coerce.number().int().min(1).default(1),
    limit: z.coerce.number().int().min(1).max(100).default(30),
  }),
  handler: async ({ query, user }: Ctx) => {
    const { page, limit, offset } = pagination(query);
    const extra = query.unread_only === 'true' ? 'and read_at is null' : '';
    const total = await one<{ count: string }>(
      `select count(*)::text as count from api.notifications where user_id = $1 ${extra}`,
      [user!.id],
    );
    const items = await q<any>(
      `select id, kind, title, body, data, read_at, created_at from api.notifications
        where user_id = $1 ${extra} order by created_at desc limit ${limit} offset ${offset}`,
      [user!.id],
    );
    return list(items, Number(total?.count ?? 0), page, limit);
  },
});

route({
  method: 'get',
  path: '/api/notifications/unread-count',
  tag: 'Notifications',
  summary: 'How many notifications I have not read',
  auth: 'any',
  handler: async ({ user }: Ctx) => {
    const row = await one<{ count: string }>(
      `select count(*)::text as count from api.notifications where user_id = $1 and read_at is null`,
      [user!.id],
    );
    return { unread: Number(row?.count ?? 0) };
  },
});

route({
  method: 'post',
  path: '/api/notifications/:id/read',
  tag: 'Notifications',
  summary: 'Mark one notification as read',
  auth: 'any',
  handler: async ({ params, user }: Ctx) => {
    const row = await one<any>(
      `update api.notifications set read_at = coalesce(read_at, now()) where id = $1 and user_id = $2 returning *`,
      [params.id, user!.id],
    );
    if (!row) throw notFound('No such notification for this account');
    return { notification: row };
  },
});

route({
  method: 'post',
  path: '/api/notifications/read-all',
  tag: 'Notifications',
  summary: 'Mark every notification as read',
  auth: 'any',
  handler: async ({ user }: Ctx) => {
    const rows = await q<{ id: string }>(
      `update api.notifications set read_at = now() where user_id = $1 and read_at is null returning id`,
      [user!.id],
    );
    return { status: 'read', count: rows.length };
  },
});

route({
  method: 'post',
  path: '/api/notifications/devices',
  tag: 'Notifications',
  summary: 'Register this device for push',
  auth: 'any',
  body: z.object({ token: z.string().trim().min(10).max(400), platform: z.enum(['ios', 'android', 'web']) }),
  handler: async ({ body, user }: Ctx) => {
    await q(
      `insert into api.push_tokens (user_id, token, platform) values ($1,$2,$3)
       on conflict (user_id, token) do update set platform = excluded.platform, updated_at = now()`,
      [user!.id, body.token, body.platform],
    );
    return { status: 'registered' };
  },
});

route({
  method: 'delete',
  path: '/api/notifications/devices/:token',
  tag: 'Notifications',
  summary: 'Forget a device token (sign out)',
  auth: 'any',
  handler: async ({ params, user }: Ctx) => {
    await q(`delete from api.push_tokens where user_id = $1 and token = $2`, [user!.id, params.token]);
    return { status: 'removed' };
  },
});
