import { z } from 'zod';
import { one, q, tx } from '../db';
import { ApiError, audit, badRequest, conflict, list, notFound, pagination } from '../util';
import { Ctx, route } from '../http';
import { enqueue } from '../jobs';
import { addMonths, clientCoachPlatformCents, commission, commissionPercent, platformOwnedCents, platformShareCents, recordPayment, refreshClientsCount, splitPayment } from '../domain';
import { coachDecisionEmail, sendMail } from '../mailer';
import { paymentDestinations } from '../plans';

const uuid = z.string().uuid();

/* ------------------------------ overview ------------------------------ */

route({
  method: 'get',
  path: '/api/admin/stats',
  tag: 'Super Admin',
  summary: 'Dashboard counters',
  auth: 'admin',
  handler: async () => {
    const users = await one<any>(
      `select count(*)::int as total,
              count(*) filter (where role = 'client')::int as clients,
              count(*) filter (where role = 'coach')::int as coaches,
              count(*) filter (where role = 'admin')::int as admins,
              count(*) filter (where email_verified_at is null)::int as unverified
         from api.users`,
    );
    const coaches = await one<any>(
      `select count(*) filter (where approval_status = 'pending')::int as pending,
              count(*) filter (where approval_status = 'approved')::int as approved,
              count(*) filter (where approval_status = 'rejected')::int as rejected
         from api.coaches`,
    );
    const subs = await one<any>(
      `select count(*) filter (where status = 'pending')::int as pending,
              count(*) filter (where status = 'active')::int as active,
              count(*) filter (where status = 'canceled')::int as canceled
         from api.subscriptions`,
    );
    const money = await one<any>(
      `select coalesce(sum(amount_cents) filter (where kind = 'client_payment'), 0)::bigint as client_cents,
              coalesce(sum(amount_cents) filter (where kind = 'coach_subscription'), 0)::bigint as coach_subscription_cents,
              coalesce(sum(amount_cents) filter (where kind = 'client_platform'), 0)::bigint as client_plan_cents,
              coalesce(sum(amount_cents), 0)::bigint as paid_cents,
              count(*)::int as payments
         from api.payments where status = 'paid'`,
    );
    const rates = await commission();
    const gross = Number(money?.paid_cents ?? 0);
    const clientGross = Number(money?.client_cents ?? 0);
    const coachSubGross = Number(money?.coach_subscription_cents ?? 0);
    const clientPlanGross = Number(money?.client_plan_cents ?? 0);
    // The coach's subscription and the client's own plan are the platform's in
    // full. Only money a client pays a coach is shared, and that is the one
    // stream a commission rate touches.
    const clientPlatform = await clientCoachPlatformCents(rates);
    const coachSubPlatform = coachSubGross + clientPlanGross;
    return {
      users,
      coaches,
      subscriptions: subs,
      payments: { paid_cents: gross, count: Number(money?.payments ?? 0) },
      commission: {
        ...rates,
        platform_cents: clientPlatform + coachSubPlatform,
        client_cents: clientGross,
        coach_subscription_cents: coachSubGross,
        client_plan_cents: clientPlanGross,
        client_platform_cents: clientPlatform,
        coach_subscription_platform_cents: coachSubPlatform,
      },
    };
  },
});

/* ------------------------------ errors ------------------------------ */

route({
  method: 'get',
  path: '/api/admin/errors',
  tag: 'Super Admin',
  summary: 'Recent server faults, newest first',
  description:
    'One row per unhandled fault, with the request id the response carried, so a report from a user can be traced to the stack that caused it. Rows older than ERROR_RETENTION_DAYS (30 by default) are deleted on a timer.',
  auth: 'admin',
  query: z.object({
    page: z.coerce.number().int().min(1).default(1),
    limit: z.coerce.number().int().min(1).max(100).default(20),
    request_id: z.string().trim().max(120).optional(),
  }),
  handler: async ({ query }: Ctx) => {
    const { page, limit, offset } = pagination(query);
    const params: unknown[] = [];
    const clause = query.request_id ? 'where request_id = $1' : '';
    if (query.request_id) params.push(query.request_id);
    const total = await one<{ count: string }>(`select count(*)::text as count from api.error_log ${clause}`, params);
    const items = await q<any>(
      `select id, message, stack, method, route, status, request_id, user_id, source, created_at
         from api.error_log ${clause} order by created_at desc limit ${limit} offset ${offset}`,
      params,
    );
    return list(items, Number(total?.count ?? 0), page, limit);
  },
});

/* ------------------------------ users ------------------------------ */

route({
  method: 'get',
  path: '/api/admin/users',
  tag: 'Super Admin',
  summary: 'List accounts',
  auth: 'admin',
  query: z.object({
    q: z.string().trim().max(80).optional(),
    role: z.enum(['client', 'coach', 'admin']).optional(),
    status: z.enum(['active', 'suspended']).optional(),
    // One coach's clients: the people whose subscription with him is on the row.
    coach_id: z.string().uuid().optional(),
    page: z.coerce.number().int().min(1).default(1),
    limit: z.coerce.number().int().min(1).max(100).default(20),
  }),
  handler: async ({ query }: Ctx) => {
    const { page, limit, offset } = pagination(query);
    // A deleted account is not an account: it stays in the audit trail, not in
    // the list of people the club is looking after.
    const where: string[] = ['u.deleted_at is null'];
    const params: unknown[] = [];
    if (query.q) {
      params.push(`%${query.q}%`);
      where.push(`(email ilike $${params.length} or full_name ilike $${params.length})`);
    }
    if (query.role) {
      params.push(query.role);
      where.push(`role = $${params.length}`);
    }
    if (query.status) {
      params.push(query.status);
      where.push(`status = $${params.length}`);
    }
    if (query.coach_id) {
      params.push(query.coach_id);
      where.push(
        `exists (select 1 from api.subscriptions s where s.client_id = u.id and s.coach_id = $${params.length})`,
      );
    }
    const clause = `where ${where.join(' and ')}`;
    const total = await one<{ count: string }>(`select count(*)::text as count from api.users u ${clause}`, params);
    const items = await q<any>(
      `select u.id, u.email, u.role, u.full_name, u.phone, u.avatar_url, u.status, u.email_verified_at, u.created_at,
              c.approval_status as coach_status, c.is_listed as coach_listed,
              (select count(*)::int from api.subscriptions s join api.users cu on cu.id = s.client_id
                where s.coach_id = u.id and s.status = 'active' and cu.deleted_at is null) as active_subscriptions,
              (select s.status from api.subscriptions s where s.client_id = u.id
                order by (s.status = 'active') desc, s.created_at desc limit 1) as subscription_status,
              (select p.name from api.subscriptions s join api.plans p on p.id = s.plan_id where s.client_id = u.id
                order by (s.status = 'active') desc, s.created_at desc limit 1) as plan_name,
              (select ku.full_name from api.subscriptions s join api.users ku on ku.id = s.coach_id where s.client_id = u.id
                order by (s.status = 'active') desc, s.created_at desc limit 1) as coach_name,
              (select g.goal from api.goal_profiles g where g.client_id = u.id order by g.created_at desc limit 1) as goal
         from api.users u left join api.coaches c on c.user_id = u.id ${clause}
        order by u.created_at desc limit ${limit} offset ${offset}`,
      params,
    );
    return list(items, Number(total?.count ?? 0), page, limit);
  },
});

route({
  method: 'get',
  path: '/api/admin/users/:id',
  tag: 'Super Admin',
  summary: 'One account in full',
  auth: 'admin',
  handler: async ({ params }: Ctx) => {
    const user = await one<any>(`select * from api.users where id = $1`, [params.id]);
    if (!user) throw notFound('No such account');
    delete user.password_hash;
    const coach = await one<any>(`select * from api.coaches where user_id = $1`, [params.id]);
    const subscriptions = await q<any>(`select * from api.subscriptions where client_id = $1 or coach_id = $1 order by created_at desc`, [
      params.id,
    ]);
    const payments = await q<any>(`select * from api.payments where client_id = $1 or coach_id = $1 order by created_at desc`, [params.id]);
    return { user, coach, subscriptions, payments };
  },
});

route({
  method: 'patch',
  path: '/api/admin/users/:id',
  tag: 'Super Admin',
  summary: 'Suspend, reactivate or rename an account',
  auth: 'admin',
  body: z.object({
    status: z.enum(['active', 'suspended']).optional(),
    full_name: z.string().trim().min(1).max(120).optional(),
    role: z.enum(['client', 'coach', 'admin']).optional(),
    avatar_url: z.string().trim().max(500).nullable().optional(),
  }),
  handler: async ({ params, body, user }: Ctx) => {
    if (params.id === user!.id && body.status === 'suspended') throw badRequest('You cannot suspend your own admin account.');
    const row = await one<any>(
      `update api.users set status = coalesce($2,status), full_name = coalesce($3,full_name), role = coalesce($4,role),
              avatar_url = case when $5::boolean then $6 else avatar_url end, updated_at = now()
        where id = $1 returning id, email, role, full_name, status, avatar_url`,
      [params.id, body.status ?? null, body.full_name ?? null, body.role ?? null, body.avatar_url !== undefined, body.avatar_url ?? null],
    );
    if (!row) throw notFound('No such account');
    if (body.role === 'coach') {
      await q(`insert into api.coaches (user_id, approval_status) values ($1,'pending') on conflict (user_id) do nothing`, [params.id]);
    }
    await audit({ actorId: user!.id, actorEmail: user!.email, action: 'user.update', entity: 'user', entityId: params.id, details: body });
    return { user: row };
  },
});

/* ------------------------------ coach approvals ------------------------------ */

async function coachApplications({ query }: Ctx) {
    // The queue is paged here rather than read whole and sliced in the browser:
    // the counts the screen prints are then the server's own, and the request
    // that carries them does not grow with the queue.
    const { page, limit, offset } = pagination(query);
    const params: unknown[] = [];
    let clause = '';
    if (query.status) {
      params.push(query.status);
      clause = `where a.status = $1`;
    }
    const totals = await one<{ status_total: string; all_total: string }>(
      `select count(*)::text as status_total, count(*)::text as all_total
         from api.coach_applications a ${clause}`,
      params,
    );
    const items = await q<any>(
      `select a.*, u.email, u.full_name, u.phone, c.approval_status, c.headline, c.bio,
              (select ru.full_name from api.users ru where ru.id = a.reviewed_by) as reviewed_by_name
         from api.coach_applications a join api.users u on u.id = a.coach_id join api.coaches c on c.user_id = a.coach_id
        ${clause} order by a.created_at asc limit ${limit} offset ${offset}`,
      params,
    );
    const allTotal = await one<{ count: string }>(`select count(*)::text as count from api.coach_applications`);
    return {
      ...list(items, Number(totals?.status_total ?? 0), page, limit),
      total_all: Number(allTotal?.count ?? 0),
    };
}

route({
  method: 'get',
  path: '/api/admin/coach-applications',
  tag: 'Super Admin',
  summary: 'Coach applications waiting for a decision',
  auth: 'admin',
  query: z.object({
    // No status means every status, which is what the console's "all" filter asks for.
    status: z.enum(['pending', 'approved', 'rejected']).optional(),
    page: z.coerce.number().int().min(1).default(1),
    limit: z.coerce.number().int().min(1).max(100).default(10),
  }),
  handler: coachApplications,

});

route({
  method: 'post',
  path: '/api/admin/coach-applications/:id/approve',
  tag: 'Super Admin',
  summary: 'Approve a coach (unlocks the coach surface)',
  auth: 'admin',
  handler: async ({ params, user }: Ctx) => {
    const application = await one<any>(`select * from api.coach_applications where id = $1`, [params.id]);
    if (!application) throw notFound('No such application');
    if (application.status === 'approved') return { status: 'already_approved', application };
    await q(`update api.coach_applications set status = 'approved', reviewed_by = $2, reviewed_at = now() where id = $1`, [
      params.id,
      user!.id,
    ]);
    await q(
      `update api.coaches set approval_status = 'approved', approved_at = now(), approved_by = $2, rejection_reason = null, updated_at = now()
        where user_id = $1`,
      [application.coach_id, user!.id],
    );
    await audit({ actorId: user!.id, actorEmail: user!.email, action: 'coach.approve', entity: 'coach', entityId: application.coach_id, ip: (user as any).ip });
    const target = await one<any>(`select email, full_name from api.users where id = $1`, [application.coach_id]);
    const mail = coachDecisionEmail({ name: target?.full_name, approved: true });
    const sent = await sendMail({ to: target!.email, ...mail });
    return { status: 'approved', coach_id: application.coach_id, email_transport: sent.transport, email_sent: sent.delivered };
  },
});

route({
  method: 'post',
  path: '/api/admin/coach-applications/:id/reject',
  tag: 'Super Admin',
  summary: 'Reject a coach application',
  auth: 'admin',
  body: z.object({ reason: z.string().trim().max(500).optional() }),
  handler: async ({ params, body, user }: Ctx) => {
    const application = await one<any>(`select * from api.coach_applications where id = $1`, [params.id]);
    if (!application) throw notFound('No such application');
    await q(
      `update api.coach_applications set status = 'rejected', review_note = $3, reviewed_by = $2, reviewed_at = now() where id = $1`,
      [params.id, user!.id, body.reason ?? null],
    );
    await q(`update api.coaches set approval_status = 'rejected', rejection_reason = $2, updated_at = now() where user_id = $1`, [
      application.coach_id,
      body.reason ?? null,
    ]);
    await audit({ actorId: user!.id, actorEmail: user!.email, action: 'coach.reject', entity: 'coach', entityId: application.coach_id, details: { reason: body.reason ?? null } });
    const target = await one<any>(`select email, full_name from api.users where id = $1`, [application.coach_id]);
    await sendMail({ to: target!.email, ...coachDecisionEmail({ name: target?.full_name, approved: false, reason: body.reason }) });
    return { status: 'rejected', coach_id: application.coach_id };
  },
});

route({
  method: 'get',
  path: '/api/admin/coaches',
  tag: 'Super Admin',
  summary: 'All coaches with their state',
  auth: 'admin',
  query: z.object({
    status: z.enum(['pending', 'approved', 'rejected']).optional(),
    q: z.string().trim().max(80).optional(),
    page: z.coerce.number().int().min(1).default(1),
    limit: z.coerce.number().int().min(1).max(200).default(20),
  }),
  handler: async ({ query }: Ctx) => {
    const { page, limit, offset } = pagination(query);
    const params: unknown[] = [];
    const where: string[] = ['u.deleted_at is null'];
    if (query.status) {
      params.push(query.status);
      where.push(`c.approval_status = $${params.length}`);
    }
    if (query.q) {
      params.push(`%${query.q}%`);
      where.push(`(u.full_name ilike $${params.length} or c.display_name ilike $${params.length} or c.headline ilike $${params.length} or c.city ilike $${params.length})`);
    }
    const clause = `where ${where.join(' and ')}`;
    const total = await one<{ count: string }>(
      `select count(*)::text as count from api.coaches c join api.users u on u.id = c.user_id ${clause}`,
      params,
    );
    // Ordered the way the console shows it: the coach with the most active
    // clients first, newest account breaking a tie.
    const items = await q<any>(
      `select * from (
         select c.*, u.email, u.full_name, u.avatar_url, u.status as account_status,
                (select count(*)::int from api.subscriptions s join api.users cu on cu.id = s.client_id
                  where s.coach_id = c.user_id and s.status = 'active' and cu.deleted_at is null) as active_clients
           from api.coaches c join api.users u on u.id = c.user_id ${clause}
       ) t order by active_clients desc, created_at desc limit ${limit} offset ${offset}`,
      params,
    );
    return list(items, Number(total?.count ?? 0), page, limit);
  },
});

route({
  method: 'patch',
  path: '/api/admin/coaches/:id',
  tag: 'Super Admin',
  summary: 'List/unlist a coach, set a personal commission rate, force approval',
  auth: 'admin',
  body: z.object({
    is_listed: z.boolean().optional(),
    commission_percent: z.coerce.number().min(0).max(100).nullable().optional(),
    approval_status: z.enum(['pending', 'approved', 'rejected']).optional(),
  }),
  handler: async ({ params, body, user }: Ctx) => {
    const row = await one<any>(
      `update api.coaches set
         is_listed = coalesce($2, is_listed),
         commission_percent = case when $3::boolean then $4 else commission_percent end,
         approval_status = coalesce($5, approval_status),
         approved_at = case when $5 = 'approved' then now() else approved_at end,
         approved_by = case when $5 = 'approved' then $6 else approved_by end,
         updated_at = now()
       where user_id = $1 returning *`,
      [params.id, body.is_listed ?? null, body.commission_percent !== undefined, body.commission_percent ?? null, body.approval_status ?? null, user!.id],
    );
    if (!row) throw notFound('No such coach');
    await audit({ actorId: user!.id, actorEmail: user!.email, action: 'coach.update', entity: 'coach', entityId: params.id, details: body });
    return { coach: row };
  },
});

/* ------------------------------ settings + money ------------------------------ */

route({
  method: 'get',
  path: '/api/admin/settings',
  tag: 'Super Admin',
  summary: 'Platform settings (the commission rate lives here)',
  auth: 'admin',
  handler: async () => {
    const rows = await q<any>(`select key, value, updated_at from api.settings order by key`);
    return { settings: rows, commission: await commission() };
  },
});

route({
  method: 'put',
  path: '/api/admin/settings/commission',
  tag: 'Super Admin',
  summary: 'Set the platform commission rate',
  description: 'Percent kept by the platform on each coach subscription payment and each client payment. 0-100.',
  auth: 'admin',
  body: z.object({
    coach_subscription_percent: z.coerce.number().min(0).max(100).optional(),
    client_payment_percent: z.coerce.number().min(0).max(100).optional(),
    basis: z.enum(['coach_subscription', 'client_payment', 'both']).nullable().optional(),
  }),
  handler: async ({ body, user }: Ctx) => {
    const current = await commission();
    const next = {
      coach_subscription_percent: body.coach_subscription_percent ?? current.coach_subscription_percent,
      client_payment_percent: body.client_payment_percent ?? current.client_payment_percent,
      // An explicit null clears the basis; leaving it out keeps the stored one.
      basis: body.basis === undefined ? current.basis : body.basis,
    };
    await q(
      `insert into api.settings (key, value, updated_by, updated_at) values ('commission', $1::jsonb, $2, now())
       on conflict (key) do update set value = excluded.value, updated_by = excluded.updated_by, updated_at = now()`,
      [JSON.stringify(next), user!.id],
    );
    await audit({ actorId: user!.id, actorEmail: user!.email, action: 'settings.commission.update', entity: 'settings', entityId: 'commission', details: { from: current, to: next } });
    return { commission: next };
  },
});

route({
  method: 'put',
  path: '/api/admin/settings/client-plan',
  tag: 'Super Admin',
  summary: "Set the price of a client's own plan",
  description:
    "What a client with no coach pays the platform for his own plan, in piastres. Both prices are the platform's in full: no commission applies to this stream.",
  auth: 'admin',
  body: z.object({
    monthly_cents: z.coerce.number().int().min(0).max(100_000_000),
    quarterly_cents: z.coerce.number().int().min(0).max(100_000_000).nullable().optional(),
  }),
  handler: async ({ body, user }: Ctx) => {
    const next = { monthly_cents: body.monthly_cents, quarterly_cents: body.quarterly_cents ?? null };
    await q(
      `insert into api.settings (key, value, updated_by, updated_at) values ('client_plan', $1::jsonb, $2, now())
       on conflict (key) do update set value = excluded.value, updated_by = excluded.updated_by, updated_at = now()`,
      [JSON.stringify(next), user!.id],
    );
    await audit({ actorId: user!.id, actorEmail: user!.email, action: 'settings.client_plan.update', entity: 'settings', entityId: 'client_plan', details: { to: next } });
    return { client_plan: next };
  },
});

route({
  method: 'put',
  path: '/api/admin/settings/client-trial',
  tag: 'Super Admin',
  summary: 'Set how many days a free trial lasts',
  description:
    'The trial starts once per client, the first time a client with no coach asks about his access. Changing this number changes future trials only: one already running keeps the end date it was given.',
  auth: 'admin',
  body: z.object({ days: z.coerce.number().int().min(1).max(365) }),
  handler: async ({ body, user }: Ctx) => {
    await q(
      `insert into api.settings (key, value, updated_by, updated_at) values ('client_trial_days', $1::jsonb, $2, now())
       on conflict (key) do update set value = excluded.value, updated_by = excluded.updated_by, updated_at = now()`,
      [JSON.stringify({ days: body.days }), user!.id],
    );
    await audit({ actorId: user!.id, actorEmail: user!.email, action: 'settings.client_trial.update', entity: 'settings', entityId: 'client_trial_days', details: { days: body.days } });
    return { client_trial_days: body.days };
  },
});

route({
  method: 'put',
  path: '/api/admin/settings/payment-destinations',
  tag: 'Super Admin',
  summary: 'Where a client or a coach sends the money',
  description:
    'A list: each entry is a kind, a label and the number or address to transfer to. Shown above the receipt upload in both apps. A fourth destination is a new entry, not a deploy.',
  auth: 'admin',
  body: z.object({
    items: z
      .array(
        z.object({
          kind: z.string().trim().min(1).max(40),
          label: z.string().trim().min(1).max(80),
          value: z.string().trim().max(120),
        }),
      )
      .max(10),
  }),
  handler: async ({ body, user }: Ctx) => {
    const items = body.items.filter((item: { value: string }) => item.value.trim() !== '');
    await q(
      `insert into api.settings (key, value, updated_by, updated_at) values ('payment_destinations', $1::jsonb, $2, now())
       on conflict (key) do update set value = excluded.value, updated_by = excluded.updated_by, updated_at = now()`,
      [JSON.stringify({ items }), user!.id],
    );
    await audit({ actorId: user!.id, actorEmail: user!.email, action: 'settings.payment_destinations.update', entity: 'settings', entityId: 'payment_destinations', details: { kinds: items.map((i: { kind: string }) => i.kind) } });
    return { items };
  },
});

route({
  method: 'get',
  path: '/api/admin/platform-plans',
  tag: 'Super Admin',
  summary: 'The plans the platform sells, by audience',
  description:
    'platform_coach is what a coach pays to be accepted; client is what a client with no coach pays for his own plan. Neither belongs to a coach, and neither carries a commission.',
  auth: 'admin',
  query: z.object({ audience: z.enum(['client', 'platform_coach']).default('client') }),
  handler: async ({ query }: Ctx) => {
    const rows = await q<any>(
      `select p.id, p.audience, p.name, p.name_ar, p.description, p.price_cents, p.currency, p.interval_months,
              p.sessions_per_month, p.features, p.features_ar, p.is_active, p.sort_order, p.created_at,
              (select count(*)::int from api.client_platform_subscriptions s where s.plan_id = p.id and s.status = 'active') as subscribers
         from api.plans p where p.audience = $1 order by p.sort_order, p.price_cents`,
      [query.audience],
    );
    return { items: rows };
  },
});

route({
  method: 'post',
  path: '/api/admin/platform-plans',
  tag: 'Super Admin',
  summary: 'Add a plan the platform sells',
  description: "A client plan has no coach: it belongs to the platform, and the money it brings is the platform's in full.",
  auth: 'admin',
  body: z.object({
    audience: z.enum(['client', 'platform_coach']).default('client'),
    name: z.string().trim().min(1).max(120),
    name_ar: z.string().trim().max(120).optional(),
    description: z.string().trim().max(400).optional(),
    price_cents: z.coerce.number().int().min(0).max(100_000_000),
    currency: z.string().trim().length(3).default('EGP'),
    interval_months: z.coerce.number().int().refine((v) => [1, 3, 6, 12].includes(v), 'interval must be 1, 3, 6 or 12 months'),
    features: z.array(z.string().trim().max(160)).max(12).default([]),
    features_ar: z.array(z.string().trim().max(160)).max(12).default([]),
    sort_order: z.coerce.number().int().default(0),
    is_active: z.boolean().default(true),
  }),
  handler: async ({ body, user }: Ctx) => {
    const row = await one<any>(
      `insert into api.plans (coach_id, audience, name, name_ar, description, price_cents, currency, interval_months, features, features_ar, sort_order, is_active, review_status)
       values (null, $11, $1, $2, $3, $4, $5, $6, $7::text[], $8::text[], $9, $10, 'approved') returning *`,
      [body.name, body.name_ar ?? null, body.description ?? null, body.price_cents, body.currency, body.interval_months, body.features, body.features_ar, body.sort_order, body.is_active, body.audience],
    );
    await audit({ actorId: user!.id, actorEmail: user!.email, action: 'client_plan.create', entity: 'plan', entityId: row.id, details: { name: body.name, price_cents: body.price_cents } });
    return { plan: row };
  },
});

route({
  method: 'patch',
  path: '/api/admin/platform-plans/:id',
  tag: 'Super Admin',
  summary: 'Change a plan the platform sells',
  auth: 'admin',
  params: z.object({ id: uuid }),
  body: z.object({
    name: z.string().trim().min(1).max(120).optional(),
    name_ar: z.string().trim().max(120).nullable().optional(),
    description: z.string().trim().max(400).nullable().optional(),
    price_cents: z.coerce.number().int().min(0).max(100_000_000).optional(),
    interval_months: z.coerce.number().int().refine((v) => [1, 3, 6, 12].includes(v), 'interval must be 1, 3, 6 or 12 months').optional(),
    features: z.array(z.string().trim().max(160)).max(12).optional(),
    features_ar: z.array(z.string().trim().max(160)).max(12).optional(),
    sort_order: z.coerce.number().int().optional(),
    is_active: z.boolean().optional(),
  }),
  handler: async ({ params, body, user }: Ctx) => {
    const row = await one<any>(
      `update api.plans set
         name = coalesce($2, name),
         name_ar = case when $3::boolean then $4 else name_ar end,
         description = case when $5::boolean then $6 else description end,
         price_cents = coalesce($7, price_cents),
         interval_months = coalesce($8, interval_months),
         features = coalesce($9::text[], features),
         features_ar = coalesce($10::text[], features_ar),
         sort_order = coalesce($11, sort_order),
         is_active = coalesce($12, is_active),
         updated_at = now()
       where id = $1 and audience in ('client', 'platform_coach') returning *`,
      [
        params.id,
        body.name ?? null,
        body.name_ar !== undefined,
        body.name_ar ?? null,
        body.description !== undefined,
        body.description ?? null,
        body.price_cents ?? null,
        body.interval_months ?? null,
        body.features ?? null,
        body.features_ar ?? null,
        body.sort_order ?? null,
        body.is_active ?? null,
      ],
    );
    if (!row) throw notFound('No client plan with that id');
    await audit({ actorId: user!.id, actorEmail: user!.email, action: 'client_plan.update', entity: 'plan', entityId: row.id, details: { price_cents: row.price_cents, is_active: row.is_active } });
    return { plan: row };
  },
});

/* ------------------------------ plans ------------------------------ */

route({
  method: 'get',
  path: '/api/admin/plans',
  tag: 'Super Admin',
  summary: 'The tiers coaches put up, and the ones waiting for review',
  auth: 'admin',
  query: z.object({
    status: z.enum(['pending', 'approved', 'rejected']).optional(),
    coach_id: uuid.optional(),
    page: z.coerce.number().int().min(1).default(1),
    limit: z.coerce.number().int().min(1).max(100).default(20),
  }),
  handler: async ({ query }: Ctx) => {
    const { page, limit, offset } = pagination(query);
    const params: unknown[] = [];
    const clauses: string[] = [];
    if (query.status) {
      params.push(query.status);
      clauses.push(`p.review_status = $${params.length}`);
    }
    if (query.coach_id) {
      params.push(query.coach_id);
      clauses.push(`p.coach_id = $${params.length}`);
    }
    const where = clauses.length ? `where ${clauses.join(' and ')}` : '';
    const total = await one<{ count: string }>(
      `select count(*)::text as count from api.plans p ${where}`,
      params,
    );
    const items = await q<any>(
      `select p.*, u.full_name as coach_name, u.email as coach_email,
              r.full_name as reviewed_by_name
         from api.plans p
         join api.users u on u.id = p.coach_id
         left join api.users r on r.id = p.reviewed_by
         ${where}
        order by case p.review_status when 'pending' then 0 else 1 end,
                 p.updated_at desc
        limit ${limit} offset ${offset}`,
      params,
    );
    return list(items, Number(total?.count ?? 0), page, limit);
  },
});

route({
  method: 'patch',
  path: '/api/admin/plans/:id',
  tag: 'Super Admin',
  summary: 'Approve, refuse or correct a tier',
  description:
    'Approving puts the tier on sale. Refusing keeps it off sale and carries the reason back to the coach. A correction is written by the admin and stays approved.',
  auth: 'admin',
  body: z.object({
    review_status: z.enum(['approved', 'rejected']).optional(),
    review_note: z.string().trim().max(500).nullable().optional(),
    name: z.string().trim().min(2).max(120).optional(),
    name_ar: z.string().trim().max(120).nullable().optional(),
    price_cents: z.coerce.number().int().min(0).max(100_000_000).optional(),
    interval_months: z.coerce
      .number()
      .int()
      .refine((v) => [1, 3, 6, 12].includes(v), 'Use 1, 3, 6 or 12')
      .optional(),
    features: z.array(z.string().trim().max(120)).max(12).optional(),
    features_ar: z.array(z.string().trim().max(120)).max(12).optional(),
    is_active: z.boolean().optional(),
  }),
  handler: async ({ params, body, user }: Ctx) => {
    const plan = await one<any>(`select * from api.plans where id = $1`, [params.id]);
    if (!plan) throw notFound('No such plan');
    const status = body.review_status ?? plan.review_status;
    const corrected =
      body.name !== undefined ||
      body.name_ar !== undefined ||
      body.price_cents !== undefined ||
      body.interval_months !== undefined ||
      body.features !== undefined ||
      body.features_ar !== undefined;
    const updated = await one<any>(
      `update api.plans set
         name = coalesce($2, name),
         name_ar = case when $3::boolean then $4::text else name_ar end,
         price_cents = coalesce($5, price_cents),
         interval_months = coalesce($6, interval_months),
         features = coalesce($7, features),
         features_ar = coalesce($8, features_ar),
         is_active = coalesce($9, is_active),
         review_status = $10,
         review_note = case when $11::boolean then $12::text else review_note end,
         reviewed_by = $13,
         reviewed_at = now(),
         updated_at = now()
       where id = $1 returning *`,
      [
        params.id,
        body.name ?? null,
        body.name_ar !== undefined,
        body.name_ar ?? null,
        body.price_cents ?? null,
        body.interval_months ?? null,
        body.features ?? null,
        body.features_ar ?? null,
        body.is_active ?? null,
        status,
        body.review_note !== undefined,
        body.review_note ?? null,
        user!.id,
      ],
    );
    await audit({
      actorId: user!.id,
      actorEmail: user!.email,
      action: corrected ? 'plan.correct' : `plan.${status}`,
      entity: 'plan',
      entityId: params.id,
      details: {
        coach_id: plan.coach_id,
        from: plan.review_status,
        to: status,
        note: body.review_note ?? null,
        changed: corrected ? body : null,
      },
    });
    return { plan: updated };
  },
});

route({
  method: 'get',
  path: '/api/admin/audit',
  tag: 'Super Admin',
  summary: 'Audit trail of admin actions',
  auth: 'admin',
  query: z.object({
    page: z.coerce.number().int().min(1).default(1),
    limit: z.coerce.number().int().min(1).max(200).default(50),
  }),
  handler: async ({ query }: Ctx) => {
    const { page, limit, offset } = pagination(query);
    const total = await one<{ count: string }>(`select count(*)::text as count from api.audit_log`);
    const items = await q<any>(
      `select id, actor_id, actor_email, action, entity, entity_id, details, ip, created_at
         from api.audit_log order by created_at desc limit ${limit} offset ${offset}`,
    );
    return list(items, Number(total?.count ?? 0), page, limit);
  },
});

route({
  method: 'get',
  path: '/api/admin/subscriptions',
  tag: 'Super Admin',
  summary: 'Subscriptions, filterable by status',
  auth: 'admin',
  query: z.object({
    status: z.enum(['pending', 'active', 'past_due', 'canceled', 'expired', 'rejected']).optional(),
    page: z.coerce.number().int().min(1).default(1),
    limit: z.coerce.number().int().min(1).max(100).default(20),
  }),
  handler: async ({ query }: Ctx) => {
    const { page, limit, offset } = pagination(query);
    const params: unknown[] = [];
    let clause = '';
    if (query.status) {
      params.push(query.status);
      clause = `where s.status = $1`;
    }
    const total = await one<{ count: string }>(`select count(*)::text as count from api.subscriptions s ${clause}`, params);
    const items = await q<any>(
      `select s.*, cu.full_name as client_name, cu.email as client_email, ku.full_name as coach_name,
              p.name as plan_name, p.price_cents, p.currency, p.interval_months
         from api.subscriptions s
         join api.users cu on cu.id = s.client_id
         join api.users ku on ku.id = s.coach_id
         join api.plans p on p.id = s.plan_id
         ${clause} order by s.created_at desc limit ${limit} offset ${offset}`,
      params,
    );
    return list(items, Number(total?.count ?? 0), page, limit);
  },
});

route({
  method: 'get',
  path: '/api/admin/memberships',
  tag: 'Super Admin',
  summary: 'Every membership in one list: coach, platform plan, and trial',
  description:
    'One row per membership wherever it lives. A subscription to a coach, a client paying the platform for his own plan, and a client on a free trial all answer the same shape, so the console shows them in one list instead of three screens. The commission column is the rate the platform takes from that row and only exists on the coach stream.',
  auth: 'admin',
  query: z.object({
    kind: z.enum(['coach', 'platform', 'trial']).optional(),
    limit: z.coerce.number().int().min(1).max(200).default(100),
  }),
  handler: async ({ query }: Ctx) => {
    // The rate the platform keeps from a client's subscription to a coach: the
    // coach's own rate when the admin set one, the admin's rate otherwise.
    const rates = await commission();
    const params: unknown[] = [rates.coach_subscription_percent];
    let where = '';
    if (query.kind) {
      params.push(query.kind);
      where = `where kind = $${params.length}`;
    }
    params.push(query.limit);
    const rows = await q<any>(
      `with rows as (
         select 'coach'::text as kind, s.id::text as id, s.status,
                s.started_at, s.current_period_end,
                p.name as plan_name, p.price_cents, p.currency, p.interval_months,
                s.client_id::text as client_id, cu.full_name as client_name,
                s.coach_id::text as coach_id, ku.full_name as coach_name,
                coalesce(c.commission_percent, $1::numeric)::text as commission_percent
           from api.subscriptions s
           left join api.plans p on p.id = s.plan_id
           left join api.users cu on cu.id = s.client_id
           left join api.users ku on ku.id = s.coach_id
           left join api.coaches c on c.user_id = s.coach_id
         union all
         select 'platform'::text, cs.id::text, cs.status,
                cs.started_at, cs.current_period_end,
                p.name, p.price_cents, p.currency, p.interval_months,
                cs.client_id::text, u.full_name, null::text, null::text, null::text
           from api.client_platform_subscriptions cs
           left join api.plans p on p.id = cs.plan_id
           left join api.users u on u.id = cs.client_id
         union all
         select 'trial'::text, t.client_id::text,
                case when t.ends_at > now() then 'active' else 'expired' end,
                t.started_at, t.ends_at,
                null::text, null::bigint, null::text, null::integer,
                t.client_id::text, u.full_name, null::text, null::text, null::text
           from api.client_trials t
           left join api.users u on u.id = t.client_id
       )
       select * from rows ${where} order by started_at desc nulls last limit $${params.length}`,
      params,
    );
    return { items: rows };
  },
});

route({
  method: 'post',
  path: '/api/admin/subscriptions/:id/approve',
  tag: 'Super Admin',
  summary: 'Approve a receipt: activates the subscription and books the payment',
  auth: 'admin',
  handler: async ({ params, user }: Ctx) => {
    const sub = await one<any>(
      `select s.*, p.price_cents, p.currency, p.interval_months from api.subscriptions s join api.plans p on p.id = s.plan_id where s.id = $1`,
      [params.id],
    );
    if (!sub) throw notFound('No such subscription');
    if (sub.status === 'active') return { status: 'already_active', subscription: sub };
    // One review, one outcome. A rejected or cancelled subscription is not a
    // pending one, and approving it again used to write a second payment row for
    // the same period.
    if (sub.status !== 'pending') {
      throw conflict(`Only a pending subscription can be approved; this one is ${sub.status}.`, 'not_pending');
    }
    const start = new Date();
    const end = await addMonths(start, sub.interval_months ?? 1);
    // Access, the money row and the coach's counter are one act: they commit
    // together or not at all. They used to be three separate writes, so a failed
    // payment left an active subscription that nobody had paid for.
    const result = await tx(async (c) => {
      const updated = await c.query(
        `update api.subscriptions set status = 'active', started_at = $2, current_period_end = $3,
           reviewed_by = $4, reviewed_at = now(), updated_at = now()
         where id = $1 and status = 'pending' returning *`,
        [params.id, start.toISOString(), end.toISOString(), user!.id],
      );
      if (!updated.rows.length) throw conflict('That subscription was reviewed a moment ago.', 'already_reviewed');
      const payment = await c.query(
        `insert into api.payments (subscription_id, client_id, coach_id, amount_cents, currency, status, method, reference, kind)
         values ($1,$2,$3,$4,$5,'paid','transfer_receipt',$6,'client_payment') returning *`,
        [sub.id, sub.client_id, sub.coach_id, sub.price_cents, sub.currency, sub.receipt_url ?? null],
      );
      await c.query(
        `update api.coaches set clients_count = (select count(*) from api.subscriptions where coach_id = $1 and status = 'active') where user_id = $1`,
        [sub.coach_id],
      );
      return { subscription: updated.rows[0], payment: payment.rows[0] };
    });
    await audit({ actorId: user!.id, actorEmail: user!.email, action: 'subscription.approve', entity: 'subscription', entityId: sub.id, details: { amount_cents: sub.price_cents, currency: sub.currency } });
    return { status: 'activated', ...result };
  },
});

route({
  method: 'post',
  path: '/api/admin/subscriptions/:id/reject',
  tag: 'Super Admin',
  summary: 'Reject a receipt',
  auth: 'admin',
  body: z.object({ reason: z.string().trim().max(500).optional() }),
  handler: async ({ params, body, user }: Ctx) => {
    const row = await one<any>(
      `update api.subscriptions set status = 'rejected', review_note = $3, reviewed_by = $2, reviewed_at = now(), updated_at = now()
        where id = $1 returning *`,
      [params.id, user!.id, body.reason ?? null],
    );
    if (!row) throw notFound('No such subscription');
    await refreshClientsCount(row.coach_id);
    await audit({ actorId: user!.id, actorEmail: user!.email, action: 'subscription.reject', entity: 'subscription', entityId: params.id, details: { reason: body.reason ?? null } });
    return { status: 'rejected', subscription: row };
  },
});

route({
  method: 'get',
  path: '/api/admin/payments',
  tag: 'Super Admin',
  summary: 'All payments',
  auth: 'admin',
  query: z.object({
    status: z.enum(['pending', 'paid', 'failed', 'refunded']).optional(),
    page: z.coerce.number().int().min(1).default(1),
    limit: z.coerce.number().int().min(1).max(100).default(20),
  }),
  handler: async ({ query }: Ctx) => {
    const { page, limit, offset } = pagination(query);
    const params: unknown[] = [];
    let clause = '';
    if (query.status) {
      params.push(query.status);
      clause = `where p.status = $1`;
    }
    const total = await one<{ count: string }>(`select count(*)::text as count from api.payments p ${clause}`, params);
    const items = await q<any>(
      `select p.*, cu.full_name as client_name, ku.full_name as coach_name
         from api.payments p
         left join api.users cu on cu.id = p.client_id
         left join api.users ku on ku.id = p.coach_id
         ${clause} order by p.created_at desc limit ${limit} offset ${offset}`,
      params,
    );
    return list(items, Number(total?.count ?? 0), page, limit);
  },
});

route({
  method: 'post',
  path: '/api/admin/payments',
  tag: 'Super Admin',
  summary: 'Record a payment by hand',
  auth: 'admin',
  body: z.object({
    subscription_id: uuid.optional(),
    // A client paying the platform for his own plan has no coach on the row.
    coach_id: uuid.optional(),
    client_id: uuid.optional(),
    // Three streams: a client paying a coach (the only one a commission is
    // taken from), a coach paying the platform for his own subscription, and a
    // client with no coach paying the platform his own subscription. The last
    // two are the platform's in full.
    kind: z.enum(['client_payment', 'coach_subscription', 'client_platform']).optional(),
    // How long this money buys: one month to a year, or nothing said.
    duration_months: z.coerce.number().int().min(1).max(12).optional(),
    amount_cents: z.coerce.number().int().min(0).max(100_000_000),
    currency: z.string().trim().length(3).default('EGP'),
    status: z.enum(['pending', 'paid', 'failed', 'refunded']).default('paid'),
    method: z.string().trim().max(40).optional(),
    reference: z.string().trim().max(120).optional(),
  }),
  handler: async ({ body, user }: Ctx) => {
    // Null, not '': an empty string into a uuid column was a 22P02 cast error
    // that surfaced as a 500 instead of a validated request.
    const row = await recordPayment({
      subscription_id: body.subscription_id ?? null,
      client_id: body.client_id ?? null,
      kind: body.kind,
      coach_id: body.coach_id ?? null,
      amount_cents: body.amount_cents,
      currency: body.currency,
      status: body.status,
      method: body.method ?? 'manual',
      reference: body.reference ?? null,
      duration_months: body.duration_months ?? null,
    });
    // Money written by hand is money somebody has to be able to explain later.
    await audit({
      actorId: user!.id,
      actorEmail: user!.email,
      action: 'payment.record',
      entity: 'payment',
      entityId: row?.id ?? null,
      details: { amount_cents: body.amount_cents, currency: body.currency, status: body.status, coach_id: body.coach_id, kind: row?.kind, duration_months: body.duration_months ?? null }, 
    });
    return { payment: row };
  },
});

route({
  method: 'get',
  path: '/api/admin/revenue',
  tag: 'Super Admin',
  summary: 'Monthly gross and the platform share',
  auth: 'admin',
  handler: async () => {
    const rates = await commission();
    // Grouped by month, kind and rate, so a coach on his own rate is charged at
    // his rate inside the month he earned it, and the two kinds never borrow
    // each other's percentage.
    const rows = await q<any>(
      `select to_char(date_trunc('month', p.created_at), 'YYYY-MM') as month,
              p.kind,
              coalesce(c.commission_percent, $1::numeric)::text as coach_percent,
              coalesce(sum(p.amount_cents), 0)::text as cents,
              count(*)::int as payments
         from api.payments p left join api.coaches c on c.user_id = p.coach_id
        where p.status = 'paid'
        group by 1, 2, 3
        order by 1 desc`,
      [rates.coach_subscription_percent],
    );
    const months = new Map<string, any>();
    for (const r of rows) {
      const m = months.get(r.month) ?? {
        month: r.month,
        gross_cents: 0,
        client_cents: 0,
        coach_subscription_cents: 0,
        client_plan_cents: 0,
        client_platform_cents: 0,
        coach_subscription_platform_cents: 0,
        payments: 0,
      };
      const cents = Number(r.cents);
      const platform = platformShareCents(r.kind, cents, rates, Number(r.coach_percent));
      if (r.kind === 'coach_subscription') {
        m.coach_subscription_cents += cents;
        m.coach_subscription_platform_cents += platform;
      } else if (r.kind === 'client_platform') {
        m.client_plan_cents = (m.client_plan_cents ?? 0) + cents;
        m.coach_subscription_platform_cents += platform;
      } else {
        m.client_cents += cents;
        m.client_platform_cents += platform;
      }
      m.gross_cents += cents;
      m.payments += r.payments;
      months.set(r.month, m);
    }
    const items = [...months.values()]
      .sort((x, y) => (x.month < y.month ? 1 : -1))
      .slice(0, 12)
      .map((m) => ({
        ...m,
        platform_cents: m.client_platform_cents + m.coach_subscription_platform_cents,
        // What the coach keeps: his client money minus the platform's share of
        // it. Coach-subscription money is his own cost, not his income.
        coach_cents: m.client_cents - m.client_platform_cents,
      }));
    return { commission: rates, items };
  },
});

route({
  method: 'get',
  path: '/api/admin/coach-earnings',
  tag: 'Super Admin',
  summary: 'Per-coach gross and net',
  auth: 'admin',
  handler: async () => {
    const rates = await commission();
    const items = await q<any>(
      `select p.coach_id, u.full_name as coach_name, coalesce(sum(p.amount_cents),0)::bigint as gross_cents,
              count(*)::int as payments, max(p.created_at) as last_payment_at, c.commission_percent
         from api.payments p join api.users u on u.id = p.coach_id left join api.coaches c on c.user_id = p.coach_id
        where p.status = 'paid' and p.kind = 'client_payment'
        group by p.coach_id, u.full_name, c.commission_percent order by gross_cents desc`,
    );
    return {
      commission: rates,
      items: items.map((r) => {
        const percent = commissionPercent(rates, r.commission_percent === null ? null : Number(r.commission_percent));
        const gross = Number(r.gross_cents);
        const share = splitPayment(gross, percent);
        return { ...r, gross_cents: gross, commission_percent: percent, commission_cents: share.platform_cents, net_cents: share.net_cents };
      }),
    };
  },
});

route({
  method: 'get',
  path: '/api/admin/applications',
  tag: 'Super Admin',
  summary: 'Alias of /api/admin/coach-applications (same handler, same answer)',
  description:
    'Kept so an older caller does not break. It used to be a second, unpaged implementation that read the whole queue and drifted from the real one; it now runs the same handler.',
  auth: 'admin',
  query: z.object({
    status: z.enum(['pending', 'approved', 'rejected']).optional(),
    page: z.coerce.number().int().min(1).default(1),
    limit: z.coerce.number().int().min(1).max(100).default(10),
  }),
  handler: coachApplications,
});

route({
  method: 'post',
  path: '/api/admin/announcements',
  tag: 'Super Admin',
  summary: 'Send an announcement to everyone, or to one role',
  description: 'Writes one notification row per recipient; push delivery is a worker concern and both apps read these rows.',
  auth: 'admin',
  body: z.object({
    title: z.string().trim().min(2).max(120).optional(),
    body: z.string().trim().min(1).max(2000),
    audience: z.enum(['all', 'client', 'coach']).default('all'),
    user_ids: z.array(uuid).max(500).optional(),
  }),
  handler: async ({ body, user }: Ctx) => {
    // The console picks people by name, so it sends their ids; a role audience
    // stays for a send that means "everyone" or "every coach".
    // "Everyone" is every account with an app to receive it. An admin has no
    // app, so a broadcast that included admins was a row nobody could ever
    // open; the audience is the two roles the apps have.
    const recipients = body.user_ids && body.user_ids.length > 0
      ? await q<{ id: string }>(`select id from api.users where status = 'active' and id = any($1::uuid[])`, [body.user_ids])
      : await q<{ id: string }>(
          body.audience === 'all'
            ? `select id from api.users where status = 'active' and role in ('coach','client')`
            : `select id from api.users where status = 'active' and role = $1`,
          body.audience === 'all' ? [] : [body.audience],
        );
    const title = body.title ?? body.body.slice(0, 60);
    for (const r of recipients) {
      const row = await q<{ id: string }>(
        `insert into api.notifications (user_id, kind, title, body, data) values ($1,'announcement',$2,$3,$4) returning id`,
        [r.id, title, body.body, JSON.stringify({ from: user!.id })],
      );
      // The row is the record; the push is queued so a broadcast to hundreds of
      // people is not hundreds of provider calls inside one request.
      await enqueue('push', {
        userId: r.id,
        message: { title, body: body.body, data: { kind: 'announcement', notification_id: row[0]?.id ?? '' } },
      });
    }
    await audit({
      actorId: user!.id,
      actorEmail: user!.email,
      action: 'announcement.send',
      entity: 'notification',
      entityId: null,
      details: { audience: body.audience, user_ids: body.user_ids?.length ?? null, recipients: recipients.length },
    });
    return { status: 'sent', recipients: recipients.length };
  },
});

route({
  method: 'get',
  path: '/api/admin/announcements',
  tag: 'Super Admin',
  summary: 'Recent announcements',
  auth: 'admin',
  query: z.object({
    page: z.coerce.number().int().min(1).default(1),
    limit: z.coerce.number().int().min(1).max(100).default(20),
  }),
  handler: async ({ query }: Ctx) => {
    const { page, limit, offset } = pagination(query);
    // The read count is the API's own: every notification row carries read_at
    // when the person opens it, so "opened by 3 of 12" is measured, not assumed.
    const total = await one<{ count: string }>(
      `select count(*)::text as count from (
         select title, body, data from api.notifications where kind = 'announcement' group by title, body, data
       ) g`,
    );
    const items = await q<any>(
      `select title, body, data, count(*)::int as recipients,
              count(*) filter (where read_at is not null)::int as reads,
              min(created_at) as sent_at
         from api.notifications where kind = 'announcement'
        group by title, body, data order by sent_at desc limit ${limit} offset ${offset}`,
    );
    return list(items, Number(total?.count ?? 0), page, limit);
  },
});

/* ------------------------------ people, in depth ------------------------------ */

/**
 * The last thing each of these people did.
 *
 * The API has no "last opened the app" column, so this answers with what the
 * data can prove: the last workout logged, meal logged, form check sent or
 * message written. The console labels it activity, not a visit, because that is
 * what it is.
 */
async function lastActivityFor(ids: string[]): Promise<Map<string, { at: string; what: string }>> {
  const result = new Map<string, { at: string; what: string }>();
  if (ids.length === 0) return result;
  const rows = await q<any>(
    `select client_id, at, what from (
       select client_id, completed_at as at, 'workout' as what from api.workout_logs where client_id = any($1::uuid[])
       union all select client_id, created_at as at, 'meal' as what from api.meal_entries where client_id = any($1::uuid[])
       union all select client_id, created_at as at, 'clip' as what from api.form_checks where client_id = any($1::uuid[])
       union all select client_id, created_at as at, 'message' as what from api.chat_messages where client_id = any($1::uuid[])
     ) t where at is not null order by at desc`,
    [ids],
  );
  for (const row of rows) {
    if (!result.has(row.client_id)) result.set(row.client_id, { at: row.at, what: row.what });
  }
  return result;
}

route({
  method: 'get',
  path: '/api/admin/coaches/:id',
  tag: 'Super Admin',
  summary: 'One coach: his plans, the people under him and what he has earned',
  auth: 'admin',
  handler: async ({ params }: Ctx) => {
    const coach = await one<any>(
      `select c.*, u.email, u.full_name, u.phone, u.avatar_url, u.status as account_status, u.created_at as joined_at
         from api.coaches c join api.users u on u.id = c.user_id where c.user_id = $1`,
      [params.id],
    );
    if (!coach) throw notFound('No such coach');

    const [plans, subs, earnings] = await Promise.all([
      q<any>(`select * from api.plans where coach_id = $1 order by sort_order, price_cents`, [params.id]),
      q<any>(
        `select s.*, cu.full_name as client_name, cu.email as client_email, p.name as plan_name
           from api.subscriptions s
           join api.users cu on cu.id = s.client_id
           join api.plans p on p.id = s.plan_id
          where s.coach_id = $1 and cu.deleted_at is null order by s.created_at desc`,
        [params.id],
      ),
      one<any>(
        `select coalesce(sum(amount_cents),0)::bigint as gross_cents, count(*)::int as payments,
                coalesce(min(currency),'EGP') as currency
           from api.payments where coach_id = $1 and status = 'paid' and kind = 'client_payment'`,
        [params.id],
      ),
    ]);

    const current = new Map<string, any>();
    for (const row of subs) {
      const existing = current.get(row.client_id);
      if (!existing || (existing.status !== 'active' && row.status === 'active')) current.set(row.client_id, row);
    }
    const activity = await lastActivityFor([...current.keys()]);

    // Counted from the rows above, not read off coaches.clients_count: that
    // column is only refreshed when an admin approves or rejects, so a client
    // who cancelled would leave this page and the coaches list disagreeing.
    const activeClients = new Set(
      subs.filter((row) => row.status === 'active').map((row) => row.client_id),
    ).size;

    return {
      coach: {
        id: coach.user_id,
        name: coach.display_name?.trim() || coach.full_name?.trim() || null,
        email: coach.email,
        phone: coach.phone,
        avatar_url: coach.avatar_url ?? null,
        headline: coach.headline,
        bio: coach.bio,
        city: coach.city,
        specialities: coach.specialities ?? null,
        years_experience: coach.years_experience,
        rating: Number(coach.rating ?? 0),
        reviews_count: coach.reviews_count ?? 0,
        clients_count: activeClients,
        is_listed: coach.is_listed,
        approval_status: coach.approval_status,
        commission_percent: coach.commission_percent,
        applied_at: coach.applied_at,
        joined_at: coach.joined_at,
        account_status: coach.account_status,
      },
      plans: plans.map((plan) => ({
        id: plan.id,
        name: plan.name,
        name_ar: plan.name_ar ?? null,
        price_cents: Number(plan.price_cents),
        currency: plan.currency,
        interval_months: plan.interval_months,
        sessions_per_month: plan.sessions_per_month ?? null,
        features: plan.features ?? [],
        features_ar: plan.features_ar ?? [],
        // The console shows whether a tier is waiting, refused or on sale. It
        // could not tell before: the row arrived without its review state.
        review_status: plan.review_status ?? 'pending',
        review_note: plan.review_note ?? null,
        is_active: plan.is_active,
      })),
      clients: [...current.values()].map((row) => ({
        id: row.client_id,
        name: row.client_name,
        email: row.client_email,
        subscription_status: row.status,
        plan_name: row.plan_name,
        started_at: row.started_at,
        period_end: row.current_period_end,
        last_activity: activity.get(row.client_id) ?? null,
      })),
      active_subscriptions: subs.filter((row) => row.status === 'active').length,
      earnings: {
        gross_cents: Number(earnings?.gross_cents ?? 0),
        currency: earnings?.currency ?? 'EGP',
        payment_count: Number(earnings?.payments ?? 0),
      },
    };
  },
});

route({
  method: 'get',
  path: '/api/admin/clients/:id',
  tag: 'Super Admin',
  summary: 'One client: his subscription, his payments, his answers and his last activity',
  auth: 'admin',
  handler: async ({ params }: Ctx) => {
    const user = await one<any>(
      `select id, email, full_name, phone, avatar_url, status, created_at from api.users where id = $1`,
      [params.id],
    );
    if (!user) throw notFound('No such client');

    const [subscription, payments, goal, activity, program, progress, formChecks, money] = await Promise.all([
      one<any>(
        `select s.*, ku.full_name as coach_name, p.name as plan_name, p.price_cents, p.currency, p.interval_months
           from api.subscriptions s
           join api.users ku on ku.id = s.coach_id
           join api.plans p on p.id = s.plan_id
          where s.client_id = $1
          order by (s.status = 'active') desc, s.created_at desc limit 1`,
        [params.id],
      ),
      q<any>(
        `select id, amount_cents, currency, status, created_at from api.payments
          where client_id = $1 order by created_at desc limit 50`,
        [params.id],
      ),
      one<any>(
        `select goal, days_per_week, weight_kg, height_cm, age, activity, created_at
           from api.goal_profiles where client_id = $1 order by created_at desc limit 1`,
        [params.id],
      ),
      lastActivityFor([params.id]),
      one<any>(
        `select id, title, weeks, is_active, created_at from api.training_programs
          where client_id = $1 order by is_active desc, created_at desc limit 1`,
        [params.id],
      ),
      one<any>(
        `select count(*)::int as sets,
                count(distinct assignment_id)::int as sessions,
                max(completed_at) as last_session_at,
                coalesce(sum(reps * weight_kg), 0)::float as volume_kg
           from api.workout_logs where client_id = $1`,
        [params.id],
      ),
      one<any>(
        `select count(*)::int as total,
                count(*) filter (where watched_at is not null)::int as watched,
                max(created_at) as latest_at
           from api.form_checks where client_id = $1`,
        [params.id],
      ),
      one<any>(
        `select count(*)::int as total, coalesce(sum(amount_cents), 0)::bigint as amount_cents
           from api.payments where client_id = $1 and status = 'paid'`,
        [params.id],
      ),
    ]);

    return {
      user,
      subscription: subscription ?? null,
      payments,
      goal: goal ?? null,
      last_activity: activity.get(params.id) ?? null,
      program: program ?? null,
      progress: progress ?? null,
      form_checks: formChecks ?? null,
      money: money ?? null,
    };
  },
});

route({
  method: 'get',
  path: '/api/admin/overview',
  tag: 'Super Admin',
  summary: 'The dashboard in one read: counters, signups by week and money by month',
  auth: 'admin',
  handler: async () => {
    const users = await one<any>(
      `select count(*)::int as total,
              count(*) filter (where role = 'client')::int as clients,
              count(*) filter (where role = 'coach')::int as coaches,
              count(*) filter (where status = 'suspended')::int as suspended
         from api.users where deleted_at is null`,
    );
    const signups = await q<any>(
      `select to_char(date_trunc('week', created_at), 'YYYY-MM-DD') as week, count(*)::int as total
         from api.users where deleted_at is null and created_at >= now() - interval '8 weeks' group by 1 order by 1`,
    );
    const revenue = await q<any>(
      `select to_char(date_trunc('month', created_at), 'YYYY-MM') as month,
              coalesce(sum(amount_cents),0)::bigint as gross_cents, count(*)::int as payments
         from api.payments where status = 'paid' group by 1 order by 1 desc limit 6`,
    );
    const subscriptions = await one<any>(
      `select count(*) filter (where status = 'pending')::int as pending,
              count(*) filter (where status = 'active')::int as active
         from api.subscriptions`,
    );
    const receipts = await one<any>(
      `select count(*)::int as waiting from api.subscriptions where receipt_url is not null and status = 'pending'`,
    );
    // Each coach's own active clients, summed: the dashboard says how many
    // people the coaches are carrying, which is not the same as the account count.
    const carried = await one<any>(
      `select coalesce(sum(n),0)::int as clients from (
         select count(*) as n from api.subscriptions where status = 'active' group by coach_id
       ) t`,
    );
    return {
      users,
      subscriptions,
      receipts,
      coaches_clients: Number(carried?.clients ?? 0),
      signups: signups.map((row) => ({ week: row.week, total: row.total })),
      revenue: revenue.map((row) => ({ month: row.month, gross_cents: Number(row.gross_cents), payments: row.payments })),
    };
  },
});

route({
  method: 'get',
  path: '/api/admin/receipts',
  tag: 'Super Admin',
  summary: 'Transfer receipts: the queue and its history',
  auth: 'admin',
  query: z.object({
    status: z.enum(['pending', 'active', 'past_due', 'canceled', 'expired', 'rejected']).optional(),
    page: z.coerce.number().int().min(1).default(1),
    limit: z.coerce.number().int().min(1).max(100).default(20),
  }),
  handler: async ({ query }: Ctx) => {
    const { page, limit, offset } = pagination(query);
    const params: unknown[] = [];
    // A pending subscription with no receipt is a person waiting for an answer,
    // so the queue shows it rather than hiding it behind the receipt filter.
    let clause = `where (s.receipt_url is not null or s.status = 'pending')`;
    if (query.status) {
      params.push(query.status);
      clause += ` and s.status = $${params.length}`;
    }
    const total = await one<{ count: string }>(
      `select count(*)::text as count from api.subscriptions s ${clause}`,
      params,
    );
    const items = await q<any>(
      `select s.id, s.client_id, s.coach_id, s.plan_id, s.status, s.receipt_url, s.reviewed_at, s.review_note,
              s.created_at, s.started_at, s.current_period_end,
              cu.full_name as client_name, ku.full_name as coach_name, p.name as plan_name,
              p.price_cents, p.currency, p.interval_months, ru.full_name as reviewed_by_name
         from api.subscriptions s
         join api.users cu on cu.id = s.client_id
         join api.users ku on ku.id = s.coach_id
         join api.plans p on p.id = s.plan_id
         left join api.users ru on ru.id = s.reviewed_by
         ${clause}
        order by s.reviewed_at desc nulls first, s.created_at desc
        limit ${limit} offset ${offset}`,
      params,
    );
    return list(items, Number(total?.count ?? 0), page, limit);
  },
});
