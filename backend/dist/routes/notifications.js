"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
const zod_1 = require("zod");
const db_1 = require("../db");
const util_1 = require("../util");
const http_1 = require("../http");
(0, http_1.route)({
    method: 'get',
    path: '/api/notifications',
    tag: 'Notifications',
    summary: 'My notifications',
    auth: 'any',
    query: zod_1.z.object({
        unread_only: zod_1.z.enum(['true', 'false']).default('false'),
        page: zod_1.z.coerce.number().int().min(1).default(1),
        limit: zod_1.z.coerce.number().int().min(1).max(100).default(30),
    }),
    handler: async ({ query, user }) => {
        const { page, limit, offset } = (0, util_1.pagination)(query);
        const extra = query.unread_only === 'true' ? 'and read_at is null' : '';
        const total = await (0, db_1.one)(`select count(*)::text as count from api.notifications where user_id = $1 ${extra}`, [user.id]);
        const items = await (0, db_1.q)(`select id, kind, title, body, data, read_at, created_at from api.notifications
        where user_id = $1 ${extra} order by created_at desc limit ${limit} offset ${offset}`, [user.id]);
        return (0, util_1.list)(items, Number(total?.count ?? 0), page, limit);
    },
});
(0, http_1.route)({
    method: 'get',
    path: '/api/notifications/unread-count',
    tag: 'Notifications',
    summary: 'How many notifications I have not read',
    auth: 'any',
    handler: async ({ user }) => {
        const row = await (0, db_1.one)(`select count(*)::text as count from api.notifications where user_id = $1 and read_at is null`, [user.id]);
        return { unread: Number(row?.count ?? 0) };
    },
});
(0, http_1.route)({
    method: 'post',
    path: '/api/notifications/:id/read',
    tag: 'Notifications',
    summary: 'Mark one notification as read',
    auth: 'any',
    handler: async ({ params, user }) => {
        const row = await (0, db_1.one)(`update api.notifications set read_at = coalesce(read_at, now()) where id = $1 and user_id = $2 returning *`, [params.id, user.id]);
        if (!row)
            throw (0, util_1.notFound)('No such notification for this account');
        return { notification: row };
    },
});
(0, http_1.route)({
    method: 'post',
    path: '/api/notifications/read-all',
    tag: 'Notifications',
    summary: 'Mark every notification as read',
    auth: 'any',
    handler: async ({ user }) => {
        const rows = await (0, db_1.q)(`update api.notifications set read_at = now() where user_id = $1 and read_at is null returning id`, [user.id]);
        return { status: 'read', count: rows.length };
    },
});
(0, http_1.route)({
    method: 'post',
    path: '/api/notifications/devices',
    tag: 'Notifications',
    summary: 'Register this device for push',
    auth: 'any',
    body: zod_1.z.object({ token: zod_1.z.string().trim().min(10).max(400), platform: zod_1.z.enum(['ios', 'android', 'web']) }),
    handler: async ({ body, user }) => {
        await (0, db_1.q)(`insert into api.push_tokens (user_id, token, platform) values ($1,$2,$3)
       on conflict (user_id, token) do update set platform = excluded.platform, updated_at = now()`, [user.id, body.token, body.platform]);
        return { status: 'registered' };
    },
});
(0, http_1.route)({
    method: 'delete',
    path: '/api/notifications/devices/:token',
    tag: 'Notifications',
    summary: 'Forget a device token (sign out)',
    auth: 'any',
    handler: async ({ params, user }) => {
        await (0, db_1.q)(`delete from api.push_tokens where user_id = $1 and token = $2`, [user.id, params.token]);
        return { status: 'removed' };
    },
});
