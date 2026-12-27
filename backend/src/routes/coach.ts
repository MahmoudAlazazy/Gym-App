import { z } from 'zod';
import { one, q, scalar, tx } from '../db';
import { ApiError, badRequest, conflict, forbidden, idempotent, list, notFound, pagination, requestKey, today } from '../util';
import { announceChatMessage, onChatMessage } from '../live';
import { Ctx, route } from '../http';
import { notify } from '../notify';
import { assertCoachOwnsClient, clientOfCoach, commission, commissionPercent, coachPlanOwned, recordPayment, splitPayment, workoutOwned } from '../domain';

/// A file a deleted message carried is not kept. Only a URL this API served is
/// touched: anything else belongs to someone else and is left alone.
async function dropUploadFor(url: string | null, ownerId: string): Promise<void> {
  if (!url) return;
  const match = /\/uploads\/([0-9a-f-]{36})$/i.exec(url);
  if (!match) return;
  await q(`delete from api.uploads where id = $1 and owner_id = $2`, [match[1], ownerId]);
}


const uuid = z.string().uuid();

/** Live chat streams one coach may hold open at once. */
const MAX_STREAMS_PER_COACH = 2;
const openStreams = new Map<string, number>();

/* ------------------------------ profile + application (pending coaches allowed) ------------------------------ */

route({
  method: 'get',
  path: '/api/coach/me',
  tag: 'Coach',
  summary: 'My coach profile and approval state',
  description: 'The only coach endpoints a not-yet-approved coach can call, together with the application ones.',
  auth: 'coach',
  handler: async ({ user }: Ctx) => {
    const coach = await one<any>(`select * from api.coaches where user_id = $1`, [user!.id]);
    // The figure on the coach row is written by the admin routes and goes stale;
    // the home summary counts the same rows live, so the profile counts them the
    // same way instead of showing a second, older number.
    const counted = await one<{ active: number }>(
      `select count(*)::int as active from api.subscriptions where coach_id = $1 and status in ('active','past_due')`,
      [user!.id],
    );
    const application = await one<any>(
      `select * from api.coach_applications where coach_id = $1 order by created_at desc limit 1`,
      [user!.id],
    );
    const plans = await q<any>(`select id, name, price_cents, currency, interval_months, is_active from api.plans where coach_id = $1`, [
      user!.id,
    ]);
    const profile = await one<any>(`select phone, avatar_url from api.users where id = $1`, [user!.id]);
    return {
      user: {
        id: user!.id,
        email: user!.email,
        full_name: user!.full_name,
        phone: profile?.phone ?? null,
        avatar_url: profile?.avatar_url ?? null,
      },
      coach: coach ? { ...coach, clients_count: Number(counted?.active ?? 0) } : coach,
      // The row carries its own submitted_at now: a draft has never been sent,
      // so it stays null instead of borrowing created_at.
      application: application ?? null,
      approved: coach?.approval_status === 'approved',
      plans,
      message:
        coach?.approval_status === 'approved'
          ? 'Approved. All coach endpoints are open.'
          : 'Waiting for an admin to approve the account. Only /api/coach/me and the application endpoints work until then.',
    };
  },
});

route({
  method: 'patch',
  path: '/api/coach/me',
  tag: 'Coach',
  summary: 'Update my public coach profile',
  auth: 'coach',
  body: z.object({
    headline: z.string().trim().max(120).optional(),
    bio: z.string().trim().max(2000).optional(),
    specialty: z.string().trim().max(80).optional(),
    city: z.string().trim().max(80).optional(),
    years_experience: z.coerce.number().int().min(0).max(70).optional(),
    cover_url: z.string().trim().max(500).optional(),
    is_listed: z.boolean().optional(),
    // The account fields the coach app's profile form edits. They live on
    // api.users, so they are written here and not through a second authority.
    full_name: z.string().trim().min(1).max(120).optional(),
    phone: z.string().trim().max(40).optional(),
    avatar_url: z.string().trim().max(500).optional(),
  }),
  handler: async ({ body, user }: Ctx) => {
    if (body.full_name !== undefined || body.phone !== undefined || body.avatar_url !== undefined) {
      await q(
        `update api.users set
           full_name = coalesce($2, full_name), phone = coalesce($3, phone),
           avatar_url = coalesce($4, avatar_url), updated_at = now()
         where id = $1`,
        [user!.id, body.full_name ?? null, body.phone ?? null, body.avatar_url ?? null],
      );
    }
    const coach = await one<any>(
      `update api.coaches set
         headline = coalesce($2, headline), bio = coalesce($3, bio), specialty = coalesce($4, specialty),
         city = coalesce($5, city), years_experience = coalesce($6, years_experience),
         cover_url = coalesce($7, cover_url), is_listed = coalesce($8, is_listed), updated_at = now()
       where user_id = $1 returning *`,
      [
        user!.id,
        body.headline ?? null,
        body.bio ?? null,
        body.specialty ?? null,
        body.city ?? null,
        body.years_experience ?? null,
        body.cover_url ?? null,
        body.is_listed ?? null,
      ],
    );
    return { coach };
  },
});

route({
  method: 'put',
  path: '/api/coach/application/draft',
  tag: 'Coach',
  summary: 'Save the application as it is being filled in',
  description:
    'The coach app saves each step as it is filled, so a half-written application survives closing the app. One draft row per coach, replaced on every save. Submitting replaces it with the pending application.',
  auth: 'coach',
  body: z.object({
    full_name: z.string().trim().max(120).nullable().optional(),
    email: z.string().trim().max(200).nullable().optional(),
    phone: z.string().trim().max(32).nullable().optional(),
    date_of_birth: z.string().regex(/^\d{4}-\d{2}-\d{2}$/, 'Use yyyy-mm-dd').nullable().optional(),
    country: z.string().trim().max(80).nullable().optional(),
    specialities: z.array(z.string().trim().min(1).max(60)).max(12).optional(),
    years_experience: z.coerce.number().int().min(0).max(70).nullable().optional(),
    certifications: z.string().trim().max(1000).nullable().optional(),
    bio: z.string().trim().max(2000).nullable().optional(),
    verification_url: z.string().trim().max(500).nullable().optional(),
  }),
  handler: async ({ body, user }: Ctx) => {
    const open = await one<any>(
      `select id, status from api.coach_applications where coach_id = $1 and status in ('pending','approved') limit 1`,
      [user!.id],
    );
    if (open) throw conflict('Your application is already with the reviewers.', 'application_locked');
    const row = await one<any>(
      `insert into api.coach_applications
         (coach_id, full_name, email, phone, date_of_birth, country, specialities, years_experience, certifications, bio, verification_url, status)
       values ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,'draft')
       on conflict (coach_id) where status = 'draft' do update set
         full_name = coalesce(excluded.full_name, api.coach_applications.full_name),
         email = coalesce(excluded.email, api.coach_applications.email),
         phone = coalesce(excluded.phone, api.coach_applications.phone),
         date_of_birth = coalesce(excluded.date_of_birth, api.coach_applications.date_of_birth),
         country = coalesce(excluded.country, api.coach_applications.country),
         specialities = case when cardinality(excluded.specialities) > 0 then excluded.specialities else api.coach_applications.specialities end,
         years_experience = coalesce(excluded.years_experience, api.coach_applications.years_experience),
         certifications = coalesce(excluded.certifications, api.coach_applications.certifications),
         bio = coalesce(excluded.bio, api.coach_applications.bio),
         verification_url = coalesce(excluded.verification_url, api.coach_applications.verification_url)
       returning *`,
      [
        user!.id,
        body.full_name ?? null,
        body.email ?? null,
        body.phone ?? null,
        body.date_of_birth ?? null,
        body.country ?? null,
        body.specialities ?? [],
        body.years_experience ?? null,
        body.certifications ?? null,
        body.bio ?? null,
        body.verification_url ?? null,
      ],
    );
    return { application: row, message: 'Draft saved.' };
  },
});

route({
  method: 'post',
  path: '/api/coach/application',
  tag: 'Coach',
  summary: 'Send the coach application (the three steps in the coach app)',
  description:
    'Takes exactly what the coach app collects: personal details from step 1, specialities chips plus years and certifications from step 2, bio and the uploaded certificate from step 3. Upload the certificate first with POST /api/uploads and send its url as `verification_url`.',
  auth: 'coach',
  body: z.object({
    full_name: z.string().trim().min(1).max(120),
    email: z.string().trim().email().max(200),
    phone: z.string().trim().min(5).max(32),
    date_of_birth: z.string().regex(/^\d{4}-\d{2}-\d{2}$/, 'Use yyyy-mm-dd'),
    country: z.string().trim().min(2).max(80),
    specialities: z.array(z.string().trim().min(2).max(60)).min(1).max(12),
    years_experience: z.coerce.number().int().min(0).max(70),
    certifications: z.string().trim().max(1000).optional(),
    bio: z.string().trim().min(1).max(2000),
    verification_url: z.string().trim().min(3).max(500),
  }),
  responses: { '409': 'An application is already waiting for review' },
  handler: async ({ body, user, req }: Ctx) =>
    idempotent({
      key: requestKey(req.headers as any),
      route: 'POST /api/coach/application',
      userId: user!.id,
      run: async () => {
        const open = await one<any>(
          `select id, status from api.coach_applications where coach_id = $1 and status = 'pending' limit 1`,
          [user!.id],
        );
        if (open) throw conflict('You already have an application waiting for review.', 'application_pending');
        const row = await one<any>(
          `insert into api.coach_applications
             (coach_id, full_name, email, phone, date_of_birth, country, specialities, years_experience, certifications, bio, verification_url, submitted_at)
           values ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11, now()) returning *`,
          [
            user!.id,
            body.full_name,
            body.email,
            body.phone,
            body.date_of_birth,
            body.country,
            body.specialities,
            body.years_experience,
            body.certifications ?? null,
            body.bio,
            body.verification_url,
          ],
        );
        await q(
          `update api.coaches set
             specialty = coalesce(specialty, $2),
             specialities = $3,
             years_experience = coalesce(years_experience, $4),
             certifications = coalesce($5, certifications),
             bio = coalesce(bio, $6),
             date_of_birth = coalesce(date_of_birth, $7),
             country = coalesce(country, $8),
             updated_at = now()
           where user_id = $1`,
          [
            user!.id,
            body.specialities[0] ?? null,
            body.specialities,
            body.years_experience,
            body.certifications ?? null,
            body.bio,
            body.date_of_birth,
            body.country,
          ],
        );
        await q(`update api.users set phone = coalesce(phone, $2), full_name = coalesce(full_name, $3) where id = $1`, [
          user!.id,
          body.phone,
          body.full_name,
        ]);
        // The draft has become the application, so it must not linger beside it.
        await q(`delete from api.coach_applications where coach_id = $1 and status = 'draft'`, [user!.id]);
        return { application: row, message: 'Application sent. An admin reviews it and the answer arrives by email.' };
      },
    }),
});

route({
  method: 'get',
  path: '/api/coach/application',
  tag: 'Coach',
  summary: 'My coach applications and their status',
  auth: 'coach',
  handler: async ({ user }: Ctx) => {
    const items = await q<any>(`select * from api.coach_applications where coach_id = $1 order by created_at desc`, [user!.id]);
    const draft = items.find((a: any) => a.status === 'draft') ?? null;
    const submitted = items.find((a: any) => a.status !== 'draft') ?? null;
    return { items, latest: submitted ?? draft, draft, submitted };
  },
});

/* ------------------------------ clients ------------------------------ */

/// The roster row: one client as both the list and the client page show him.
/// Written once, so the two pages cannot disagree about the same client.
const ROSTER_COLUMNS = `select u.id, u.email, u.full_name, u.phone, u.avatar_url,
              s.id as subscription_id, s.status as subscription_status,
              s.current_period_end, s.created_at as joined_on,
              p.name as plan_name,
              (select count(*)::int from api.workout_assignments a where a.client_id = u.id and a.coach_id = $1 and a.status = 'done') as workouts_done,
              ((select count(*)::int from api.workout_assignments a
                 where a.client_id = u.id and a.coach_id = $1 and a.status = 'done'
                   and a.scheduled_for >= date_trunc('week', (now() at time zone 'Africa/Cairo')::date)::date)
               + (select count(*)::int from api.sessions bs
                   where bs.client_id = u.id and bs.coach_id = $1 and bs.status = 'completed'
                     and bs.starts_at >= date_trunc('week', (now() at time zone 'Africa/Cairo')::date))) as sessions_this_week,
              (select max(a.scheduled_for) from api.workout_assignments a
                where a.client_id = u.id and a.coach_id = $1 and a.status = 'done') as last_trained_on,
              (select max(m.created_at) from api.chat_messages m where m.client_id = u.id and m.coach_id = $1) as last_message_at,
              (select m.body from api.chat_messages m where m.client_id = u.id and m.coach_id = $1
                order by m.created_at desc limit 1) as last_message,
              (select count(*)::int from api.chat_messages m
                where m.client_id = u.id and m.coach_id = $1 and m.sender_id = u.id and m.read_at is null) as unread_messages,
              p.name as plan_name, p.name_ar as plan_name_ar,
              tp.id as program_id, tp.title as program_title, tp.title_ar as program_title_ar,
              tp.weeks as program_weeks,
              tp.created_at as program_started_at,
              nx.scheduled_for as next_session_on, nx.title as next_session_title,
              nx.title_ar as next_session_title_ar,
              gp.goal, gp.weight_kg, gp.height_cm, gp.age, gp.experience_level,
              gp.days_per_week, gp.place, gp.injuries, gp.notes,
              gp.created_at as answers_at`;

const ROSTER_FROM = `from api.subscriptions s join api.users u on u.id = s.client_id
         left join api.plans p on p.id = s.plan_id
         left join lateral (select t.* from api.training_programs t
                             where t.client_id = u.id and t.coach_id = $1 and t.is_active
                             order by t.created_at desc limit 1) tp on true
         left join lateral (
           select x.scheduled_for, x.title, x.title_ar from (
             select a.scheduled_for::timestamptz as scheduled_for, w.title, w.name_ar as title_ar
               from api.workout_assignments a join api.workouts w on w.id = a.workout_id
              where a.client_id = u.id and a.coach_id = $1
                and a.status in ('scheduled','in_progress')
                and a.scheduled_for >= (now() at time zone 'Africa/Cairo')::date
             union all
             select b.start_at as scheduled_for, b.title, b.title_ar from (
               select se.starts_at as start_at, coalesce(se.title, bw.title) as title,
                      coalesce(se.title, bw.name_ar) as title_ar
                 from api.sessions se left join api.workouts bw on bw.id = se.workout_id
                where se.client_id = u.id and se.coach_id = $1
                  and se.status = 'scheduled' and se.starts_at >= now()
             ) b
           ) x order by x.scheduled_for asc limit 1
         ) nx on true
         left join lateral (select g.* from api.goal_profiles g
                             where g.client_id = u.id order by g.created_at desc limit 1) gp on true`;

route({
  method: 'get',
  path: '/api/coach/clients',
  tag: 'Coach',
  summary: 'My client roster, a page at a time',
  description:
    'The roster is paged: `page` starts at 1 and `limit` is capped at 100. ' +
    '`has_more` says whether another page exists, so a list can grow as it is scrolled ' +
    'instead of reading every client to show the first few.',
  auth: 'coach-approved',
  query: z.object({
    q: z.string().trim().max(80).optional(),
    page: z.coerce.number().int().min(1).max(100000).optional(),
    limit: z.coerce.number().int().min(1).max(100).optional(),
  }),
  handler: async ({ query, user }: Ctx) => {
    const { page, limit, offset } = pagination(query);
    const params: unknown[] = [user!.id];
    let clause = '';
    if (query.q) {
      params.push(`%${query.q}%`);
      clause = `and (u.full_name ilike $${params.length} or u.email ilike $${params.length})`;
    }
    const where = `s.coach_id = $1 and s.status in ('active','past_due') and u.deleted_at is null ${clause}`;
    const total = await scalar<number>(`select count(*)::int ${ROSTER_FROM} where ${where}`, params);
    const items = await q<any>(
      `${ROSTER_COLUMNS} ${ROSTER_FROM} where ${where} order by u.full_name limit ${limit} offset ${offset}`,
      params,
    );
    return list(items, Number(total ?? items.length), page, limit);
  },
});

route({
  method: 'get',
  path: '/api/coach/clients/:id',
  tag: 'Coach',
  summary: 'One client: profile, targets, programme, recent workouts',
  auth: 'coach-approved',
  handler: async ({ params, user }: Ctx) => {
    const client = await clientOfCoach(user!.id, params.id);
    // The same row the roster lists, so the page opened from the list and the
    // page opened from a deep link show one client the same way.
    const roster = await one<any>(
      `${ROSTER_COLUMNS} ${ROSTER_FROM} where s.coach_id = $1 and u.id = $2 limit 1`,
      [user!.id, params.id],
    );
    const goal = await one<any>(`select * from api.goal_profiles where client_id = $1 order by created_at desc limit 1`, [params.id]);
    const targets = await q<any>(
      `select * from api.nutrition_targets where client_id = $1 order by effective_from desc, created_at desc limit 5`,
      [params.id],
    );
    const program = await one<any>(
      `select * from api.training_programs where client_id = $1 and coach_id = $2 and is_active order by created_at desc limit 1`,
      [params.id, user!.id],
    );
    const assignments = await q<any>(
      `select a.id, a.scheduled_for, a.status, a.program_id, a.created_at,
              w.title, w.name_ar as title_ar, tp.title as program_title, tp.title_ar as program_title_ar,
              (a.status <> 'scheduled' or a.scheduled_for <= (now() at time zone 'Africa/Cairo')::date) as sent
         from api.workout_assignments a
         join api.workouts w on w.id = a.workout_id
         left join api.training_programs tp on tp.id = a.program_id
        where a.client_id = $1 and a.coach_id = $2
        order by a.scheduled_for desc limit 60`,
      [params.id, user!.id],
    );
    const meals = await q<any>(
      `select e.*, m.name as library_meal_name
         from api.meal_entries e
         left join api.meals m on m.id = e.meal_id
        where e.client_id = $1
        order by e.created_at desc limit 10`,
      [params.id],
    );
    return { client, roster, goal_profile: goal, nutrition_targets: targets, program, recent_assignments: assignments, recent_meals: meals };
  },
});

route({
  method: 'patch',
  path: '/api/coach/clients/:clientId/meals/:mealId',
  tag: 'Coach',
  summary: 'Take the photo off a meal the client logged',
  description:
    'A photo attached to a check-in can be the wrong one. The coach can take it off the entry; the entry and its numbers stay, so the day is not lost.',
  auth: 'coach-approved',
  body: z.object({ photo_url: z.null() }),
  handler: async ({ params, body, user }: Ctx) => {
    await assertCoachOwnsClient(user!.id, params.clientId);
    const row = await one<any>(
      `update api.meal_entries
          set photo_url = $3
        where id = $1 and client_id = $2
        returning id, client_id, eaten_on, meal_slot, name, photo_url`,
      [params.mealId, params.clientId, body.photo_url],
    );
    if (!row) throw notFound('No such meal entry for that client');
    return row;
  },
});

route({
  method: 'get',
  path: '/api/coach/clients/:id/progress',
  tag: 'Coach',
  summary: 'A client\'s training numbers',
  auth: 'coach-approved',
  handler: async ({ params, user }: Ctx) => {
    await assertCoachOwnsClient(user!.id, params.id);
    const workouts = await one<any>(
      `select count(*) filter (where status = 'done')::int as done, count(*)::int as total
         from api.workout_assignments where client_id = $1 and coach_id = $2 and scheduled_for >= (now() at time zone 'Africa/Cairo')::date - interval '30 days'`,
      [params.id, user!.id],
    );
    const sets = await one<any>(
      `select count(*)::int as sets, coalesce(sum(weight_kg * reps),0)::float as volume_kg
         from api.workout_logs where client_id = $1 and completed_at >= now() - interval '30 days'`,
      [params.id],
    );
    const weight = await q<any>(
      `select weight_kg, created_at from api.goal_profiles where client_id = $1 order by created_at desc limit 10`,
      [params.id],
    );
    return { workouts, sets, weight_history: weight };
  },
});

route({
  method: 'put',
  path: '/api/coach/clients/:id/targets',
  tag: 'Coach',
  summary: 'Approve or change a client\'s nutrition targets',
  auth: 'coach-approved',
  body: z.object({
    energy_kcal: z.coerce.number().min(500).max(8000),
    protein_g: z.coerce.number().min(0).max(500),
    carb_g: z.coerce.number().min(0).max(1000),
    fat_g: z.coerce.number().min(0).max(400),
    fibre_g: z.coerce.number().min(0).max(200).optional(),
    effective_from: z.string().regex(/^\d{4}-\d{2}-\d{2}$/).default(today()),
  }),
  handler: async ({ params, body, user }: Ctx) => {
    await assertCoachOwnsClient(user!.id, params.id);
    const row = await one<any>(
      `insert into api.nutrition_targets (client_id, coach_id, effective_from, energy_kcal, protein_g, carb_g, fat_g, fibre_g, source, approved_at, approved_by)
       values ($1,$2,$3,$4,$5,$6,$7,$8,'coach',now(),$2) returning *`,
      [params.id, user!.id, body.effective_from, body.energy_kcal, body.protein_g, body.carb_g, body.fat_g, body.fibre_g ?? null],
    );
    return { target: row, message: 'Targets approved. The client sees them immediately.' };
  },
});

/* ------------------------------ plans ------------------------------ */

route({
  method: 'get',
  path: '/api/coach/plans',
  tag: 'Coach',
  summary: 'My plans',
  auth: 'coach-approved',
  handler: async ({ user }: Ctx) => {
    const items = await q<any>(`select * from api.plans where coach_id = $1 order by sort_order, price_cents`, [user!.id]);
    return { items };
  },
});

route({
  method: 'post',
  path: '/api/coach/plans',
  tag: 'Coach',
  summary: 'Create a plan',
  auth: 'coach-approved',
  body: z.object({
    name: z.string().trim().min(2).max(120),
    description: z.string().trim().max(1000).optional(),
    price_cents: z.coerce.number().int().min(0).max(100_000_000),
    currency: z.string().trim().length(3).default('EGP'),
    interval_months: z.coerce.number().int().refine((v) => [1, 3, 6, 12].includes(v), 'Use 1, 3, 6 or 12'),
    sessions_per_month: z.coerce.number().int().min(0).max(60).optional(),
    features: z.array(z.string().trim().max(120)).max(12).default([]),
    // The same tier in Arabic, for a client reading the app in Arabic.
    name_ar: z.string().trim().min(2).max(120).optional(),
    features_ar: z.array(z.string().trim().max(120)).max(12).default([]),
    sort_order: z.coerce.number().int().min(0).max(1000).default(0),
  }),
  handler: async ({ body, user }: Ctx) => {
    // A tier a client can buy is a price somebody reviewed: it is created
    // pending, and the admin's approval is what puts it on sale.
    const row = await one<any>(
      `insert into api.plans (coach_id, name, description, price_cents, currency, interval_months,
                              sessions_per_month, features, sort_order, name_ar, features_ar, review_status)
       values ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,'pending') returning *`,
      [
        user!.id,
        body.name,
        body.description ?? null,
        body.price_cents,
        body.currency.toUpperCase(),
        body.interval_months,
        body.sessions_per_month ?? null,
        body.features,
        body.sort_order,
        body.name_ar ?? null,
        body.features_ar,
      ],
    );
    return {
      plan: row,
      message: 'Sent for review. It goes on sale once an admin approves it.',
    };
  },
});

route({
  method: 'patch',
  path: '/api/coach/plans/:id',
  tag: 'Coach',
  summary: 'Edit a plan',
  auth: 'coach-approved',
  body: z.object({
    name: z.string().trim().min(2).max(120).optional(),
    description: z.string().trim().max(1000).optional(),
    price_cents: z.coerce.number().int().min(0).max(100_000_000).optional(),
    // A tier's length and its session count were set once at creation and could
    // never be corrected, which left a coach with a wrong "3 months" on his own
    // price list and no way to fix it.
    interval_months: z.coerce
      .number()
      .int()
      .refine((v) => [1, 3, 6, 12].includes(v), 'Use 1, 3, 6 or 12')
      .optional(),
    sessions_per_month: z.coerce.number().int().min(0).max(60).nullable().optional(),
    is_active: z.boolean().optional(),
    features: z.array(z.string().trim().max(120)).max(12).optional(),
    name_ar: z.string().trim().max(120).nullable().optional(),
    features_ar: z.array(z.string().trim().max(120)).max(12).optional(),
  }),
  handler: async ({ params, body, user }: Ctx) => {
    await coachPlanOwned(user!.id, params.id);
    // Changing what a client buys is what needs review again. Turning a tier off
    // is not a price change, so it keeps the approval it had.
    const repriced =
      body.name !== undefined ||
      body.description !== undefined ||
      body.price_cents !== undefined ||
      body.interval_months !== undefined ||
      body.sessions_per_month !== undefined ||
      body.features !== undefined ||
      body.name_ar !== undefined ||
      body.features_ar !== undefined;
    const row = await one<any>(
      `update api.plans set
         name = coalesce($3, name), description = coalesce($4, description),
         price_cents = coalesce($5, price_cents), is_active = coalesce($6, is_active),
         features = coalesce($7, features), updated_at = now(),
         interval_months = coalesce($8, interval_months),
         sessions_per_month = case when $9::boolean then $10::int else sessions_per_month end,
         name_ar = case when $11::boolean then $12::text else name_ar end,
         features_ar = coalesce($13, features_ar),
         review_status = case when $14::boolean then 'pending' else review_status end,
         reviewed_by = case when $14::boolean then null else reviewed_by end,
         reviewed_at = case when $14::boolean then null else reviewed_at end,
         review_note = case when $14::boolean then null else review_note end
       where id = $1 and coach_id = $2 returning *`,
      [
        params.id,
        user!.id,
        body.name ?? null,
        body.description ?? null,
        body.price_cents ?? null,
        body.is_active ?? null,
        body.features ?? null,
        body.interval_months ?? null,
        body.sessions_per_month !== undefined,
        body.sessions_per_month ?? null,
        body.name_ar !== undefined,
        body.name_ar ?? null,
        body.features_ar ?? null,
        repriced,
      ],
    );
    return {
      plan: row,
      message: repriced
        ? 'Sent for review. The change goes on sale once an admin approves it.'
        : 'Saved.',
    };
  },
});

route({
  method: 'delete',
  path: '/api/coach/plans/:id',
  tag: 'Coach',
  summary: 'Retire a plan (soft delete)',
  auth: 'coach-approved',
  handler: async ({ params, user }: Ctx) => {
    await coachPlanOwned(user!.id, params.id);
    await q(`update api.plans set is_active = false, updated_at = now() where id = $1 and coach_id = $2`, [params.id, user!.id]);
    return { status: 'retired', id: params.id };
  },
});

/* ------------------------------ workouts ------------------------------ */

route({
  method: 'get',
  path: '/api/coach/workouts',
  tag: 'Coach',
  summary: 'My workout templates',
  auth: 'coach-approved',
  handler: async ({ user }: Ctx) => {
    const items = await q<any>(
      `select w.*, (select count(*)::int from api.workout_exercises e where e.workout_id = w.id) as exercise_count,
              (select coalesce(sum(e.sets),0)::int from api.workout_exercises e where e.workout_id = w.id) as total_sets,
              ((select count(*)::int from api.workout_assignments a
                 where a.workout_id = w.id and a.coach_id = $1
                   and a.scheduled_for >= date_trunc('week', (now() at time zone 'Africa/Cairo')::date)::date)
               + (select count(*)::int from api.sessions bs
                   where bs.workout_id = w.id and bs.coach_id = $1 and bs.status <> 'canceled'
                     and bs.starts_at >= date_trunc('week', (now() at time zone 'Africa/Cairo')::date))) as assigned_this_week
         from api.workouts w where w.coach_id = $1 and w.archived_at is null order by w.created_at desc`,
      [user!.id],
    );
    // The catalogue carries each exercise's picture; the row only points at it.
    // Joined here so a session list costs one request and still draws the
    // exercise thumbnails, instead of a lookup per exercise.
    const exercises = await q<any>(
      `select e.workout_id, e.name, e.sets, e.reps, e.rest_seconds, e.target_muscle, e.notes,
              c.media_path, c.media_clip_path
         from api.workout_exercises e join api.workouts w on w.id = e.workout_id
         left join api.exercise_catalogue c on c.id = e.catalogue_id
        where w.coach_id = $1 and w.archived_at is null order by e.position_index, e.created_at`,
      [user!.id],
    );
    const byWorkout = new Map<string, any[]>();
    for (const exercise of exercises) {
      const list = byWorkout.get(exercise.workout_id) ?? [];
      list.push(exercise);
      byWorkout.set(exercise.workout_id, list);
    }
    return { items: items.map((w: any) => ({ ...w, exercises: byWorkout.get(w.id) ?? [] })) };
  },
});

route({
  method: 'post',
  path: '/api/coach/workouts',
  tag: 'Coach',
  summary: 'Create a workout template with its exercises',
  auth: 'coach-approved',
  body: z.object({
    title: z.string().trim().min(2).max(120),
    // Nullable as well as optional: a client that sends the field with nothing
    // in it means the same thing as one that leaves it out. PATCH already read
    // it that way, and this is what made a session without a description
    // impossible to create.
    description: z.string().trim().max(1000).nullable().optional(),
    level: z.enum(['beginner', 'intermediate', 'advanced']).default('intermediate'),
    duration_minutes: z.coerce.number().int().min(5).max(300).nullable().optional(),
    cover_url: z.string().trim().max(500).nullable().optional(),
    exercises: z
      .array(
        z.object({
          catalogue_id: z.string().trim().max(40).optional(),
          name: z.string().trim().min(2).max(120),
          sets: z.coerce.number().int().min(1).max(20).default(3),
          reps: z.string().trim().max(20).default('10'),
          rest_seconds: z.coerce.number().int().min(0).max(600).default(60),
          // The load the coach prescribes, in kg. Null means he did not set one,
          // which reads as bodyweight or "go by feel".
          target_weight_kg: z.coerce.number().min(0).max(1000).nullable().optional(),
          target_muscle: z.string().trim().max(60).optional(),
          video_url: z.string().trim().max(500).optional(),
          notes: z.string().trim().max(500).optional(),
        }),
      )
      .max(40)
      .default([]),
  }),
  handler: async ({ body, user }: Ctx) => {
    // The template and its exercises are one workout: a failure half way used to
    // leave an empty template behind.
    return tx(async (c) => {
      const created = await c.query(
        `insert into api.workouts (coach_id, title, description, level, duration_minutes, cover_url)
         values ($1,$2,$3,$4,$5,$6) returning *`,
        [user!.id, body.title, body.description ?? null, body.level, body.duration_minutes ?? null, body.cover_url ?? null],
      );
      const workout = created.rows[0];
      const exercises = [];
      for (let i = 0; i < body.exercises.length; i++) {
        const e = body.exercises[i];
        const row = await c.query(
          `insert into api.workout_exercises (workout_id, catalogue_id, name, sets, reps, rest_seconds, target_muscle, video_url, notes, position_index, target_weight_kg)
           values ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11) returning *`,
          [workout.id, e.catalogue_id ?? null, e.name, e.sets, e.reps, e.rest_seconds, e.target_muscle ?? null, e.video_url ?? null, e.notes ?? null, i, e.target_weight_kg ?? null],
        );
        exercises.push(row.rows[0]);
      }
      return { workout, exercises };
    });
  },
});

route({
  method: 'get',
  path: '/api/coach/workouts/:id',
  tag: 'Coach',
  summary: 'One workout template with its exercises',
  auth: 'coach-approved',
  handler: async ({ params, user }: Ctx) => {
    const workout = await workoutOwned(user!.id, params.id);
    const exercises = await q<any>(
      `select e.*, c.media_path, c.media_clip_path
         from api.workout_exercises e
         left join api.exercise_catalogue c on c.id = e.catalogue_id
        where e.workout_id = $1 order by e.position_index, e.created_at`,
      [workout.id],
    );
    return { workout, exercises };
  },
});

route({
  method: 'patch',
  path: '/api/coach/workouts/:id',
  tag: 'Coach',
  summary: 'Edit a workout template',
  auth: 'coach-approved',
  body: z.object({
    title: z.string().trim().min(2).max(120).optional(),
    description: z.string().trim().max(1000).nullable().optional(),
    level: z.enum(['beginner', 'intermediate', 'advanced']).optional(),
    duration_minutes: z.coerce.number().int().min(5).max(300).nullable().optional(),
    cover_url: z.string().trim().max(500).nullable().optional(),
    exercises: z
      .array(
        z.object({
          // The row this exercise already is. Sent back on an edit so the
          // update lands on it instead of replacing every row: the id is what
          // keeps the prescribed weight, the catalogue link and anything the
          // client has logged against the exercise.
          id: z.string().uuid().optional(),
          catalogue_id: z.string().trim().max(40).nullable().optional(),
          name: z.string().trim().min(2).max(120),
          sets: z.coerce.number().int().min(1).max(20).default(3),
          reps: z.string().trim().max(20).default('10'),
          rest_seconds: z.coerce.number().int().min(0).max(600).default(60),
          target_muscle: z.string().trim().max(60).nullable().optional(),
          target_weight_kg: z.coerce.number().min(0).max(500).nullable().optional(),
          video_url: z.string().trim().max(500).nullable().optional(),
          notes: z.string().trim().max(500).nullable().optional(),
        }),
      )
      .max(40)
      .optional(),
  }),
  handler: async ({ params, body, user }: Ctx) => {
    await workoutOwned(user!.id, params.id);
    const sets: string[] = [];
    const values: unknown[] = [params.id, user!.id];
    const add = (column: string, value: unknown) => {
      values.push(value);
      sets.push(`${column} = $${values.length}`);
    };
    if (body.title !== undefined) add('title', body.title);
    if (body.description !== undefined) add('description', body.description);
    if (body.level !== undefined) add('level', body.level);
    if (body.duration_minutes !== undefined) add('duration_minutes', body.duration_minutes);
    if (body.cover_url !== undefined) add('cover_url', body.cover_url);
    sets.push('updated_at = now()');
    const row = await one<any>(
      `update api.workouts set ${sets.join(', ')} where id = $1 and coach_id = $2 returning *`,
      values,
    );

    // The editor saves the whole exercise list. An exercise the coach removed
    // still has to go, but the ones he kept are updated in place: deleting and
    // re-inserting the list gave every exercise a new id and dropped the
    // prescribed weight and the catalogue link on the way through.
    let exercises = null;
    if (body.exercises) {
      const list = body.exercises as Array<Record<string, any>>;
      const kept = list.map((e) => e.id).filter((id): id is string => typeof id === 'string');
      exercises = await tx(async (c) => {
        // The rows the coach removed go first: after the inserts below, a new
        // row's id is not in `kept` either, and the same delete would take the
        // exercises that were just added with it.
        await c.query(
          `delete from api.workout_exercises where workout_id = $1 and id <> all($2::uuid[])`,
          [params.id, kept],
        );
        for (const [index, e] of list.entries()) {
          if (typeof e.id === 'string') {
            // `and workout_id = $2` keeps an id from another coach's workout
            // from being written through this route.
            await c.query(
              `update api.workout_exercises
                  set catalogue_id = $3, name = $4, sets = $5, reps = $6,
                      rest_seconds = $7, target_muscle = $8, video_url = $9,
                      notes = $10, position_index = $11, target_weight_kg = $12
                where id = $1 and workout_id = $2`,
              [
                e.id,
                params.id,
                e.catalogue_id ?? null,
                e.name,
                e.sets ?? 3,
                e.reps ?? '10',
                e.rest_seconds ?? 60,
                e.target_muscle ?? null,
                e.video_url ?? null,
                e.notes ?? null,
                index,
                e.target_weight_kg ?? null,
              ],
            );
          } else {
            await c.query(
              `insert into api.workout_exercises
                 (workout_id, catalogue_id, name, sets, reps, rest_seconds,
                  target_muscle, video_url, notes, position_index, target_weight_kg)
               values ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11)`,
              [
                params.id,
                e.catalogue_id ?? null,
                e.name,
                e.sets ?? 3,
                e.reps ?? '10',
                e.rest_seconds ?? 60,
                e.target_muscle ?? null,
                e.video_url ?? null,
                e.notes ?? null,
                index,
                e.target_weight_kg ?? null,
              ],
            );
          }
        }
        const { rows } = await c.query(
          `select * from api.workout_exercises where workout_id = $1 order by position_index`,
          [params.id],
        );
        return rows;
      });
    }
    return { workout: row, exercises };
  },
});

route({
  method: 'delete',
  path: '/api/coach/workouts/:id',
  tag: 'Coach',
  summary: 'Retire a workout template (archived, never deleted)',
  description:
    'The row is archived, not dropped. `workout_assignments.workout_id` and `workout_logs.assignment_id` are ON DELETE CASCADE, so a real delete took every assignment and every logged set of every client who ever trained it with it - irreversibly. An archived template disappears from every list and cannot be assigned again, and the history stays.',
  auth: 'coach-approved',
  handler: async ({ params, user }: Ctx) => {
    await workoutOwned(user!.id, params.id);
    await q(`update api.workouts set archived_at = now(), updated_at = now() where id = $1 and coach_id = $2`, [
      params.id,
      user!.id,
    ]);
    return { status: 'archived', id: params.id };
  },
});

route({
  method: 'post',
  path: '/api/coach/workouts/:id/exercises',
  tag: 'Coach',
  summary: 'Add an exercise to a workout template',
  auth: 'coach-approved',
  body: z.object({
    catalogue_id: z.string().trim().max(40).optional(),
    name: z.string().trim().min(2).max(120),
    sets: z.coerce.number().int().min(1).max(20).default(3),
    reps: z.string().trim().max(20).default('10'),
    rest_seconds: z.coerce.number().int().min(0).max(600).default(60),
    target_weight_kg: z.coerce.number().min(0).max(1000).nullable().optional(),
    target_muscle: z.string().trim().max(60).optional(),
    video_url: z.string().trim().max(500).optional(),
    notes: z.string().trim().max(500).optional(),
  }),
  handler: async ({ params, body, user }: Ctx) => {
    await workoutOwned(user!.id, params.id);
    const pos = await one<{ next: number }>(
      `select coalesce(max(position_index) + 1, 0) as next from api.workout_exercises where workout_id = $1`,
      [params.id],
    );
    const row = await one<any>(
      `insert into api.workout_exercises (workout_id, catalogue_id, name, sets, reps, rest_seconds, target_muscle, video_url, notes, position_index, target_weight_kg)
       values ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11) returning *`,
      [params.id, body.catalogue_id ?? null, body.name, body.sets, body.reps, body.rest_seconds, body.target_muscle ?? null, body.video_url ?? null, body.notes ?? null, pos?.next ?? 0, body.target_weight_kg ?? null],
    );
    return { exercise: row };
  },
});

route({
  method: 'delete',
  path: '/api/coach/workouts/:id/exercises/:exerciseId',
  tag: 'Coach',
  summary: 'Remove an exercise from a workout template',
  auth: 'coach-approved',
  handler: async ({ params, user }: Ctx) => {
    await workoutOwned(user!.id, params.id);
    const rows = await q<{ id: string }>(`delete from api.workout_exercises where id = $1 and workout_id = $2 returning id`, [
      params.exerciseId,
      params.id,
    ]);
    if (!rows.length) throw notFound('No such exercise in that workout');
    return { status: 'deleted', id: rows[0].id };
  },
});

/* ------------------------------ assignments + programmes ------------------------------ */

route({
  method: 'post',
  path: '/api/coach/assignments',
  tag: 'Coach',
  summary: 'Assign a workout to a client on a date',
  auth: 'coach-approved',
  body: z.object({
    workout_id: uuid,
    client_id: uuid,
    scheduled_for: z.string().regex(/^\d{4}-\d{2}-\d{2}$/).default(today()),
    program_id: uuid.optional(),
  }),
  handler: async ({ body, user }: Ctx) => {
    await assertCoachOwnsClient(user!.id, body.client_id);
    await workoutOwned(user!.id, body.workout_id);
    if (body.program_id) {
      const program = await one<any>(`select id from api.training_programs where id = $1 and coach_id = $2`, [
        body.program_id,
        user!.id,
      ]);
      if (!program) throw badRequest('No such programme for this coach');
    }
    const row = await one<any>(
      `insert into api.workout_assignments (workout_id, client_id, coach_id, scheduled_for, program_id)
       values ($1,$2,$3,$4,$5) returning *`,
      [body.workout_id, body.client_id, user!.id, body.scheduled_for, body.program_id ?? null],
    );
    return { assignment: row };
  },
});

route({
  method: 'get',
  path: '/api/coach/assignments',
  tag: 'Coach',
  summary: 'Assignments I handed out',
  auth: 'coach-approved',
  query: z.object({
    client_id: uuid.optional(),
    status: z.enum(['scheduled', 'in_progress', 'done', 'skipped']).optional(),
    from: z.string().regex(/^\d{4}-\d{2}-\d{2}$/).optional(),
    to: z.string().regex(/^\d{4}-\d{2}-\d{2}$/).optional(),
    sort: z.enum(['asc', 'desc']).default('desc'),
    limit: z.coerce.number().int().min(1).max(200).default(100),
  }),
  handler: async ({ query, user }: Ctx) => {
    const params: unknown[] = [user!.id];
    const where = [`a.coach_id = $1`];
    if (query.client_id) {
      params.push(query.client_id);
      where.push(`a.client_id = $${params.length}`);
    }
    if (query.status) {
      params.push(query.status);
      where.push(`a.status = $${params.length}`);
    }
    if (query.from) {
      params.push(query.from);
      where.push(`a.scheduled_for >= $${params.length}`);
    }
    if (query.to) {
      params.push(query.to);
      where.push(`a.scheduled_for <= $${params.length}`);
    }
    const order = query.sort === 'asc' ? 'asc' : 'desc';
    const items = await q<any>(
      `select a.*, w.title, w.name_ar as title_ar, u.full_name as client_name,
              tp.title as program_title, tp.title_ar as program_title_ar,
              w.duration_minutes
         from api.workout_assignments a
         join api.workouts w on w.id = a.workout_id
         join api.users u on u.id = a.client_id
         left join api.training_programs tp on tp.id = a.program_id
        where ${where.join(' and ')} order by a.scheduled_for ${order} limit ${query.limit}`,
      params,
    );
    return { items };
  },
});

route({
  method: 'get',
  path: '/api/coach/programs',
  tag: 'Coach',
  summary: 'Programmes I built',
  auth: 'coach-approved',
  handler: async ({ user }: Ctx) => {
    const items = await q<any>(
      `select p.*, u.full_name as client_name,
              (select count(distinct a.client_id)::int from api.workout_assignments a where a.program_id = p.id) as assigned_clients
         from api.training_programs p left join api.users u on u.id = p.client_id
        where p.coach_id = $1 order by p.created_at desc`,
      [user!.id],
    );
    const days = await q<any>(
      `select d.program_id, d.week_index, d.day_of_week, d.workout_id, d.label, d.label_ar,
              w.title as workout_title, w.name_ar as workout_title_ar,
              (select count(*)::int from api.workout_exercises e where e.workout_id = d.workout_id) as exercise_count,
              (select coalesce(sum(e.sets),0)::int from api.workout_exercises e where e.workout_id = d.workout_id) as total_sets
         from api.program_days d
         join api.training_programs p on p.id = d.program_id
         left join api.workouts w on w.id = d.workout_id
        where p.coach_id = $1
        order by d.week_index, d.day_of_week`,
      [user!.id],
    );
    const byProgram = new Map<string, any[]>();
    for (const day of days) {
      const list = byProgram.get(day.program_id) ?? [];
      list.push(day);
      byProgram.set(day.program_id, list);
    }
    return { items: items.map((p: any) => ({ ...p, days: byProgram.get(p.id) ?? [] })) };
  },
});

route({
  method: 'post',
  path: '/api/coach/programs',
  tag: 'Coach',
  summary: 'Create a programme (optionally for one client)',
  auth: 'coach-approved',
  body: z.object({
    title: z.string().trim().min(2).max(120),
    goal: z.string().trim().max(80).optional(),
    weeks: z.coerce.number().int().min(1).max(52).default(4),
    notes: z.string().trim().max(2000).optional(),
    client_id: uuid.optional(),
  }),
  handler: async ({ body, user }: Ctx) => {
    if (body.client_id) await assertCoachOwnsClient(user!.id, body.client_id);
    const row = await one<any>(
      `insert into api.training_programs (coach_id, client_id, title, goal, weeks, notes)
       values ($1,$2,$3,$4,$5,$6) returning *`,
      [user!.id, body.client_id ?? null, body.title, body.goal ?? null, body.weeks, body.notes ?? null],
    );
    return { program: row };
  },
});

route({
  method: 'patch',
  path: '/api/coach/programs/:id',
  tag: 'Coach',
  summary: 'Rename a programme, change its length, its goal or its notes',
  auth: 'coach-approved',
  body: z.object({
    title: z.string().trim().min(2).max(120).optional(),
    weeks: z.coerce.number().int().min(1).max(52).optional(),
    goal: z.string().trim().max(80).nullable().optional(),
    notes: z.string().trim().max(2000).nullable().optional(),
  }),
  handler: async ({ params, body, user }: Ctx) => {
    const sets: string[] = [];
    const values: unknown[] = [params.id, user!.id];
    if (body.title !== undefined) {
      values.push(body.title);
      sets.push(`title = $${values.length}`);
    }
    if (body.weeks !== undefined) {
      values.push(body.weeks);
      sets.push(`weeks = $${values.length}`);
    }
    if (body.goal !== undefined) {
      values.push(body.goal);
      sets.push(`goal = $${values.length}`);
    }
    if (body.notes !== undefined) {
      values.push(body.notes);
      sets.push(`notes = $${values.length}`);
    }
    if (!sets.length) throw badRequest('Nothing to change');
    sets.push('updated_at = now()');
    const row = await one<any>(
      `update api.training_programs set ${sets.join(', ')} where id = $1 and coach_id = $2 returning *`,
      values,
    );
    if (!row) throw notFound('No such programme for this coach');
    return { program: row };
  },
});

route({
  method: 'put',
  path: '/api/coach/programs/:id/days',
  tag: 'Coach',
  summary: 'Write a programme\'s whole day grid',
  description: 'The grid is replaced, not merged: a day turned back into a rest day has no row afterwards.',
  auth: 'coach-approved',
  body: z.object({
    days: z
      .array(
        z.object({
          week_index: z.coerce.number().int().min(1).max(52),
          day_of_week: z.coerce.number().int().min(1).max(7),
          workout_id: uuid.nullable().optional(),
          label: z.string().trim().max(60).nullable().optional(),
        }),
      )
      .max(400),
  }),
  handler: async ({ params, body, user }: Ctx) => {
    const program = await one<any>(`select id, weeks from api.training_programs where id = $1 and coach_id = $2`, [
      params.id,
      user!.id,
    ]);
    if (!program) throw notFound('No such programme for this coach');
    const seen = new Set<string>();
    for (const day of body.days) {
      const key = `${day.week_index}-${day.day_of_week}`;
      if (seen.has(key)) throw badRequest(`Week ${day.week_index} day ${day.day_of_week} appears twice`);
      seen.add(key);
      if (day.week_index > program.weeks) {
        throw badRequest(`Week ${day.week_index} is past the ${program.weeks} weeks of this programme`);
      }
      if (!day.workout_id && !day.label?.trim()) {
        throw badRequest(`Week ${day.week_index} day ${day.day_of_week} has neither a session nor a label; leave rest days out`);
      }
    }
    const grid = body.days as Array<{ week_index: number; day_of_week: number; workout_id?: string | null; label?: string | null }>;
    const workoutIds = [...new Set(grid.map((d) => d.workout_id).filter((id): id is string => Boolean(id)))];
    if (workoutIds.length) {
      const owned = await one<any>(
        `select count(*)::int as count from api.workouts where coach_id = $1 and id = any($2::uuid[])`,
        [user!.id, workoutIds],
      );
      if (Number(owned?.count ?? 0) !== workoutIds.length) throw badRequest('One of those sessions is not yours');
    }
    // Two statements in one transaction, not one statement with a data-modifying
    // CTE: every sub-statement of a single query sees the same snapshot, so the
    // INSERT could not see the rows the DELETE had just removed and hit the
    // unique index on (program, week, day). That failed every save of a grid
    // that kept a day where it already was.
    await tx(async (c) => {
      await c.query(`delete from api.program_days where program_id = $1`, [params.id]);
      if (body.days.length === 0) return;
      await c.query(
        `insert into api.program_days (program_id, week_index, day_of_week, workout_id, label)
         select $1, grid.week_index, grid.day_of_week, grid.workout_id, grid.label
           from unnest($2::int[], $3::int[], $4::uuid[], $5::text[]) as grid(week_index, day_of_week, workout_id, label)`,
        [
          params.id,
          body.days.map((d: any) => d.week_index),
          body.days.map((d: any) => d.day_of_week),
          body.days.map((d: any) => d.workout_id ?? null),
          body.days.map((d: any) => (d.label?.trim() ? d.label.trim() : null)),
        ],
      );
    });
    const days = await q<any>(
      `select d.week_index, d.day_of_week, d.workout_id, d.label, w.title as workout_title
         from api.program_days d left join api.workouts w on w.id = d.workout_id
        where d.program_id = $1 order by d.week_index, d.day_of_week`,
      [params.id],
    );
    return { days, message: 'Grid saved.' };
  },
});

route({
  method: 'delete',
  path: '/api/coach/programs/:id',
  tag: 'Coach',
  summary: 'Delete a programme and its grid',
  auth: 'coach-approved',
  handler: async ({ params, user }: Ctx) => {
    const row = await one<any>(`delete from api.training_programs where id = $1 and coach_id = $2 returning id`, [
      params.id,
      user!.id,
    ]);
    if (!row) throw notFound('No such programme for this coach');
    return { status: 'deleted', id: row.id };
  },
});

route({
  method: 'post',
  path: '/api/coach/programs/:id/days',
  tag: 'Coach',
  summary: 'Add a day to a programme',
  auth: 'coach-approved',
  body: z.object({
    week_index: z.coerce.number().int().min(1).max(52).default(1),
    day_of_week: z.coerce.number().int().min(1).max(7),
    workout_id: uuid.optional(),
    label: z.string().trim().max(60).optional(),
  }),
  handler: async ({ params, body, user }: Ctx) => {
    const program = await one<any>(`select * from api.training_programs where id = $1 and coach_id = $2`, [params.id, user!.id]);
    if (!program) throw notFound('No such programme for this coach');
    if (body.workout_id) await workoutOwned(user!.id, body.workout_id);
    const row = await one<any>(
      `insert into api.program_days (program_id, week_index, day_of_week, workout_id, label)
       values ($1,$2,$3,$4,$5) returning *`,
      [params.id, body.week_index, body.day_of_week, body.workout_id ?? null, body.label ?? null],
    );
    return { day: row };
  },
});

route({
  method: 'post',
  path: '/api/coach/programs/:id/assign',
  tag: 'Coach',
  summary: 'Give a programme to a client',
  auth: 'coach-approved',
  body: z.object({ client_id: uuid }),
  handler: async ({ params, body, user }: Ctx) => {
    await assertCoachOwnsClient(user!.id, body.client_id);
    const row = await one<any>(
      `update api.training_programs set client_id = $3, is_active = true, updated_at = now()
        where id = $1 and coach_id = $2 returning *`,
      [params.id, user!.id, body.client_id],
    );
    if (!row) throw notFound('No such programme for this coach');
    return { program: row };
  },
});

/* ------------------------------ sessions ------------------------------ */

route({
  method: 'get',
  path: '/api/coach/sessions',
  tag: 'Coach',
  summary: 'Sessions on my calendar',
  auth: 'coach-approved',
  query: z.object({
    when: z.enum(['upcoming', 'past', 'all']).default('upcoming'),
    page: z.coerce.number().int().min(1).optional(),
    limit: z.coerce.number().int().min(1).max(200).optional(),
  }),
  handler: async ({ query, user }: Ctx) => {
    const filter = query.when === 'upcoming' ? `and s.starts_at >= now()` : query.when === 'past' ? `and s.starts_at < now()` : '';
    const { page, limit, offset } = pagination(query);
    const total = await scalar<number>(`select count(*)::int from api.sessions s where s.coach_id = $1 ${filter}`, [user!.id]);
    const items = await q<any>(
      `select s.*, u.full_name as client_name, w.title as workout_title
         from api.sessions s
         join api.users u on u.id = s.client_id
         left join api.workouts w on w.id = s.workout_id
        where s.coach_id = $1 ${filter} order by s.starts_at desc limit ${limit} offset ${offset}`,
      [user!.id],
    );
    // `items` stays where it was: the page fields are added beside it, so a
    // client that reads only `items` keeps working unchanged.
    return list(items, Number(total ?? items.length), page, limit);
  },
});

route({
  method: 'post',
  path: '/api/coach/sessions',
  tag: 'Coach',
  summary: 'Book a session with a client',
  auth: 'coach-approved',
  body: z.object({
    client_id: uuid,
    starts_at: z.string().datetime(),
    ends_at: z.string().datetime(),
    title: z.string().trim().max(120).optional(),
    // The template the client will train that day. Optional: an appointment is
    // still an appointment without one.
    workout_id: uuid.optional(),
    location: z.string().trim().max(200).optional(),
    notes: z.string().trim().max(1000).optional(),
  }),
  handler: async ({ body, user }: Ctx) => {
    await assertCoachOwnsClient(user!.id, body.client_id);
    if (new Date(body.ends_at) <= new Date(body.starts_at)) throw badRequest('ends_at must be after starts_at');
    // A workout id from another coach is not a workout id: it would put his
    // template on this coach's calendar, and the client would read it.
    let title = body.title ?? null;
    if (body.workout_id) {
      const workout = await one<{ title: string }>(
        `select title from api.workouts where id = $1 and coach_id = $2`,
        [body.workout_id, user!.id],
      );
      if (!workout) throw notFound('No such workout for this coach');
      title = title ?? workout.title;
    }
    const row = await one<any>(
      `insert into api.sessions (client_id, coach_id, title, workout_id, starts_at, ends_at, location, notes)
       values ($1,$2,$3,$4,$5,$6,$7,$8) returning *`,
      [
        body.client_id,
        user!.id,
        title,
        body.workout_id ?? null,
        body.starts_at,
        body.ends_at,
        body.location ?? null,
        body.notes ?? null,
      ],
    );
    return { session: row };
  },
});

route({
  method: 'patch',
  path: '/api/coach/sessions/:id',
  tag: 'Coach',
  summary: 'Update a session (status, notes, time)',
  auth: 'coach-approved',
  body: z.object({
    status: z.enum(['scheduled', 'completed', 'canceled', 'no_show']).optional(),
    starts_at: z.string().datetime().optional(),
    ends_at: z.string().datetime().optional(),
    notes: z.string().trim().max(1000).optional(),
  }),
  handler: async ({ params, body, user }: Ctx) => {
    const row = await one<any>(
      `update api.sessions set status = coalesce($3,status), starts_at = coalesce($4,starts_at),
         ends_at = coalesce($5,ends_at), notes = coalesce($6,notes), updated_at = now()
       where id = $1 and coach_id = $2 returning *`,
      [params.id, user!.id, body.status ?? null, body.starts_at ?? null, body.ends_at ?? null, body.notes ?? null],
    );
    if (!row) throw notFound('No such session');
    return { session: row };
  },
});

/* ------------------------------ meals library ------------------------------ */

route({
  method: 'get',
  path: '/api/coach/meals',
  tag: 'Coach',
  summary: 'My meal library, a page at a time',
  description:
    'Paged like the roster: `page` starts at 1, `limit` is capped at 100, and `has_more` says ' +
    'whether another page exists.',
  auth: 'coach-approved',
  query: z.object({
    q: z.string().trim().max(80).optional(),
    page: z.coerce.number().int().min(1).max(100000).optional(),
    limit: z.coerce.number().int().min(1).max(100).optional(),
  }),
  handler: async ({ query, user }: Ctx) => {
    const { page, limit, offset } = pagination(query);
    const params: unknown[] = [user!.id];
    let clause = '';
    if (query.q) {
      params.push(`%${query.q}%`);
      clause = `and (name ilike $${params.length} or name_ar ilike $${params.length})`;
    }
    const total = await scalar<number>(`select count(*)::int from api.meals where coach_id = $1 ${clause}`, params);
    const items = await q<any>(
      `select * from api.meals where coach_id = $1 ${clause} order by name limit ${limit} offset ${offset}`,
      params,
    );
    return list(items, Number(total ?? items.length), page, limit);
  },
});

route({
  method: 'post',
  path: '/api/coach/meals',
  tag: 'Coach',
  summary: 'Add a meal to my library',
  auth: 'coach-approved',
  body: z.object({
    name: z.string().trim().min(1).max(120),
    name_ar: z.string().trim().max(120).optional(),
    kcal: z.coerce.number().min(0).max(5000).optional(),
    protein_g: z.coerce.number().min(0).max(500).optional(),
    carbs_g: z.coerce.number().min(0).max(500).optional(),
    fat_g: z.coerce.number().min(0).max(500).optional(),
    category: z.string().trim().max(60).optional(),
    photo_url: z.string().trim().max(500).optional(),
  }),
  handler: async ({ body, user }: Ctx) => {
    const row = await one<any>(
      `insert into api.meals (coach_id, name, name_ar, kcal, protein_g, carbs_g, fat_g, category, photo_url)
       values ($1,$2,$3,$4,$5,$6,$7,$8,$9) returning *`,
      [
        user!.id,
        body.name,
        body.name_ar ?? null,
        body.kcal ?? null,
        body.protein_g ?? null,
        body.carbs_g ?? null,
        body.fat_g ?? null,
        body.category ?? null,
        body.photo_url ?? null,
      ],
    );
    return { meal: row };
  },
});

route({
  method: 'patch',
  path: '/api/coach/meals/:id',
  tag: 'Coach',
  summary: 'Edit a meal in my library',
  auth: 'coach-approved',
  body: z.object({
    name: z.string().trim().min(1).max(120).optional(),
    name_ar: z.string().trim().max(120).optional(),
    kcal: z.coerce.number().min(0).max(5000).optional(),
    protein_g: z.coerce.number().min(0).max(500).optional(),
    carbs_g: z.coerce.number().min(0).max(500).optional(),
    fat_g: z.coerce.number().min(0).max(500).optional(),
    category: z.string().trim().max(60).optional(),
    photo_url: z.string().trim().max(500).optional(),
  }),
  handler: async ({ params, body, user }: Ctx) => {
    const row = await one<any>(
      `update api.meals set
         name = coalesce($3,name), name_ar = coalesce($4,name_ar), kcal = coalesce($5,kcal),
         protein_g = coalesce($6,protein_g), carbs_g = coalesce($7,carbs_g), fat_g = coalesce($8,fat_g),
         category = coalesce($9,category), photo_url = coalesce($10,photo_url), updated_at = now()
       where id = $1 and coach_id = $2 returning *`,
      [
        params.id,
        user!.id,
        body.name ?? null,
        body.name_ar ?? null,
        body.kcal ?? null,
        body.protein_g ?? null,
        body.carbs_g ?? null,
        body.fat_g ?? null,
        body.category ?? null,
        body.photo_url ?? null,
      ],
    );
    if (!row) throw notFound('No such meal in your library');
    return { meal: row };
  },
});

route({
  method: 'delete',
  path: '/api/coach/meals/:id',
  tag: 'Coach',
  summary: 'Remove a meal from my library',
  auth: 'coach-approved',
  handler: async ({ params, user }: Ctx) => {
    const rows = await q<{ id: string }>(`delete from api.meals where id = $1 and coach_id = $2 returning id`, [params.id, user!.id]);
    if (!rows.length) throw notFound('No such meal in your library');
    return { status: 'deleted', id: rows[0].id };
  },
});

/* ------------------------------ form checks + chat ------------------------------ */

route({
  method: 'get',
  path: '/api/coach/form-checks',
  tag: 'Coach',
  summary: 'Form-check clips sent to me',
  auth: 'coach-approved',
  query: z.object({ status: z.enum(['pending', 'reviewed']).optional() }),
  handler: async ({ query, user }: Ctx) => {
    const params: unknown[] = [user!.id];
    let clause = '';
    if (query.status) {
      params.push(query.status);
      clause = `and f.status = $${params.length}`;
    }
    const items = await q<any>(
      `select f.*, u.full_name as client_name from api.form_checks f join api.users u on u.id = f.client_id
        where f.coach_id = $1 ${clause} order by f.created_at desc limit 100`,
      params,
    );
    return { items };
  },
});

route({
  method: 'patch',
  path: '/api/coach/form-checks/:id/watched',
  tag: 'Coach',
  summary: 'Mark a form-check clip as opened',
  auth: 'coach-approved',
  handler: async ({ params, user }: Ctx) => {
    const row = await one<any>(
      `update api.form_checks set watched_at = coalesce(watched_at, now())
        where id = $1 and coach_id = $2 returning *`,
      [params.id, user!.id],
    );
    if (!row) throw notFound('No such clip for this coach');
    return { form_check: row };
  },
});

route({
  method: 'post',
  path: '/api/coach/form-checks/:id/reply',
  tag: 'Coach',
  summary: 'Answer a form-check clip',
  auth: 'coach-approved',
  body: z.object({ reply: z.string().trim().min(1).max(2000) }),
  handler: async ({ params, body, user }: Ctx) => {
    // The client app tells him the coach answers in the chat, so the answer is
    // written where he will read it: on the clip and in the thread. One
    // transaction, so a saved answer always has the message beside it.
    const row = await tx(async (c) => {
      const updated = await c.query(
        `update api.form_checks set reply = $3, replied_at = now(), status = 'reviewed'
          where id = $1 and coach_id = $2 returning *`,
        [params.id, user!.id, body.reply],
      );
      const check = updated.rows[0];
      if (!check) return null;
      await c.query(
        `insert into api.chat_messages (client_id, coach_id, sender_id, body)
         values ($1,$2,$3,$4)`,
        [check.client_id, user!.id, user!.id, body.reply],
      );
      return check;
    });
    if (!row) throw notFound('No such form check');
    return { form_check: row };
  },
});

/* --------------------------- form-check analysis --------------------------- */

/**
 * The clip's stored analysis and the coach's review of it.
 *
 * Both are read together because the screen needs both: the report to show and
 * the review to continue. A clip that has never been analysed answers with two
 * nulls rather than a 404, because "not analysed yet" is a state of the clip and
 * not an error.
 */
route({
  method: 'get',
  path: '/api/coach/form-checks/:id/analysis',
  tag: 'Coach',
  summary: 'The stored analysis and review for one of my clips',
  auth: 'coach-approved',
  handler: async ({ params, user }: Ctx) => {
    const clip = await one<any>(`select id from api.form_checks where id = $1 and coach_id = $2`, [
      params.id,
      user!.id,
    ]);
    if (!clip) throw notFound('No such clip for this coach');
    const row = await one<any>(
      `select report, review, created_at, reviewed_at from api.form_check_analyses
        where form_check_id = $1 and coach_id = $2`,
      [params.id, user!.id],
    );
    return { report: row?.report ?? null, review: row?.review ?? null };
  },
});

/**
 * Stores an analysis.
 *
 * The report is written by the coach's own phone, so the server does not
 * re-derive it; it validates the shape and the exercise, and refuses a body that
 * is not an analysis. Writing the same clip twice replaces the row: a re-run is a
 * new reading of the same clip, not a second analysis to choose between.
 */
route({
  method: 'put',
  path: '/api/coach/form-checks/:id/analysis',
  tag: 'Coach',
  summary: 'Store an analysis for one of my clips',
  auth: 'coach-approved',
  body: z.object({
    exercise_id: z.string().trim().min(1).max(40),
    exercise_label: z.string().trim().max(80).optional(),
    status: z.enum(['pending', 'downloading', 'processing', 'completed', 'failed', 'reviewed']),
    model_version: z.string().trim().max(80).optional(),
    analysis_version: z.coerce.number().int().min(1).max(1000).optional(),
    confidence: z.coerce.number().min(0).max(1).optional(),
    issues: z.array(z.unknown()).max(200).optional(),
    limitations: z.array(z.unknown()).max(50).optional(),
    repetitions: z.array(z.unknown()).max(500).optional(),
  }).passthrough(),
  handler: async ({ params, body, user }: Ctx) => {
    const clip = await one<any>(`select id from api.form_checks where id = $1 and coach_id = $2`, [
      params.id,
      user!.id,
    ]);
    if (!clip) throw notFound('No such clip for this coach');
    const row = await one<any>(
      `insert into api.form_check_analyses
         (form_check_id, coach_id, exercise_id, status, model_version, analysis_version, report)
       values ($1,$2,$3,$4,$5,$6,$7::jsonb)
       on conflict (form_check_id) do update set
         exercise_id = excluded.exercise_id,
         status = excluded.status,
         model_version = excluded.model_version,
         analysis_version = excluded.analysis_version,
         report = excluded.report
       returning form_check_id, created_at`,
      [
        params.id,
        user!.id,
        body.exercise_id,
        body.status,
        body.model_version ?? null,
        body.analysis_version ?? 1,
        JSON.stringify(body),
      ],
    );
    return { stored: true, created_at: row?.created_at ?? null };
  },
});

/**
 * Stores the coach's review: what he accepted, what he rejected, his own
 * wording and the moments he marked.
 *
 * This is still not the message. The message itself goes to the client through
 * the clip's own reply, in the chat, so there is one path to a client and not
 * two. The review is kept so a coach who closes the app finds his work where he
 * left it.
 */
route({
  method: 'put',
  path: '/api/coach/form-checks/:id/analysis/review',
  tag: 'Coach',
  summary: 'Store my review of a clip\'s analysis',
  auth: 'coach-approved',
  body: z.object({
    findings: z.array(z.unknown()).max(200).optional(),
    marks: z.array(z.unknown()).max(200).optional(),
    notes: z.string().max(4000).optional(),
    approved_at: z.string().trim().max(40).optional(),
  }).passthrough(),
  handler: async ({ params, body, user }: Ctx) => {
    const row = await one<any>(
      `update api.form_check_analyses
          set review = $3::jsonb, reviewed_at = now()
        where form_check_id = $1 and coach_id = $2
        returning form_check_id, reviewed_at`,
      [params.id, user!.id, JSON.stringify(body)],
    );
    if (!row) throw notFound('This clip has no stored analysis to review');
    return { stored: true, reviewed_at: row.reviewed_at };
  },
});

route({
  method: 'get',
  path: '/api/coach/chat/:clientId',
  tag: 'Coach',
  summary: 'Messages with one client',
  auth: 'coach-approved',
  query: z.object({ before: z.string().datetime().optional(), limit: z.coerce.number().int().min(1).max(100).default(50) }),
  handler: async ({ params, query, user }: Ctx) => {
    await assertCoachOwnsClient(user!.id, params.clientId);
    const args: unknown[] = [params.clientId, user!.id];
    let clause = '';
    if (query.before) {
      args.push(query.before);
      clause = `and created_at < $${args.length}`;
    }
    const items = await q<any>(
      `select * from api.chat_messages m
        where client_id = $1 and coach_id = $2 ${clause}
          and not exists (
            select 1 from api.chat_message_hides h
             where h.message_id = m.id and h.user_id = $2)
        order by created_at desc limit ${query.limit}`,
      args,
    );
    return { items: items.reverse() };
  },
});

route({
  method: 'post',
  path: '/api/coach/chat/:clientId/read',
  tag: 'Coach',
  summary: "Mark a client's messages read",
  description:
    'A read is a GET and stays one: marking messages read is a write, so it has its own call and is not repeated by a retry.',
  auth: 'coach-approved',
  handler: async ({ params, user }: Ctx) => {
    await assertCoachOwnsClient(user!.id, params.clientId);
    const row = await one<{ count: number }>(
      `with marked as (
         update api.chat_messages set read_at = now()
          where client_id = $1 and coach_id = $2 and sender_id <> $2 and read_at is null
          returning 1)
       select count(*)::int as count from marked`,
      [params.clientId, user!.id],
    );
    return { marked: row?.count ?? 0 };
  },
});

route({
  method: 'get',
  path: '/api/coach/chat/:clientId/stream',
  tag: 'Coach',
  summary: 'Live chat: new messages for one client, as they arrive',
  description:
    'A server-sent stream. Each event is `event: message` with the same row the chat returns. ' +
    'A comment line every 20 seconds keeps the connection open through proxies. ' +
    'The client keeps a slow poll as its fallback for when the stream drops.',
  auth: 'coach-approved',
  handler: async ({ params, user, req, res }: Ctx) => {
    // The same ownership check the read and the send make: a stream is not a
    // way to watch a client that is not his.
    await assertCoachOwnsClient(user!.id, params.clientId);
    // An open stream holds a socket and a listener for as long as the app keeps
    // it, and nothing used to limit how many one coach could open.
    const open = openStreams.get(user!.id) ?? 0;
    if (open >= MAX_STREAMS_PER_COACH) {
      throw new ApiError(429, 'too_many_streams', 'You already have two live chats open. Close one and try again.');
    }
    openStreams.set(user!.id, open + 1);
    res.writeHead(200, {
      'Content-Type': 'text/event-stream; charset=utf-8',
      'Cache-Control': 'no-cache, no-transform',
      Connection: 'keep-alive',
      // Nginx and Render's proxy both buffer a stream without this.
      'X-Accel-Buffering': 'no',
    });
    res.write(': connected\n\n');
    const unsubscribe = onChatMessage((signal) => {
      if (signal.clientId !== params.clientId || signal.coachId !== user!.id) return;
      // The signal carries ids, not the row: the stream reads the message it
      // names. The event the app receives is the same shape it always was.
      void (async () => {
        try {
          const row = signal.message ?? (await one<any>(`select * from api.chat_messages where id = $1`, [signal.messageId]));
          if (!row) return;
          res.write(`event: message\ndata: ${JSON.stringify(row)}\n\n`);
        } catch (error: any) {
          console.error('[live] stream read failed', error?.message || error);
        }
      })();
    });
    const heartbeat = setInterval(() => {
      try {
        res.write(': ping\n\n');
      } catch {
        /* the close handler below cleans up */
      }
    }, 20_000);
    if (typeof heartbeat.unref === 'function') heartbeat.unref();
    let closed = false;
    const done = () => {
      if (closed) return;
      closed = true;
      clearInterval(heartbeat);
      unsubscribe();
      const left = (openStreams.get(user!.id) ?? 1) - 1;
      if (left <= 0) openStreams.delete(user!.id);
      else openStreams.set(user!.id, left);
      try {
        res.end();
      } catch {
        /* already gone */
      }
    };
    req.on('close', done);
    req.on('error', done);
    // A write into a socket that died throws on the response, not on the request.
    res.on('error', done);
    // The response stays open, so the handler returns nothing to wrap.
    return undefined;
  },
});

route({
  method: 'post',
  path: '/api/coach/chat/:clientId',
  tag: 'Coach',
  summary: 'Send a message to one client',
  auth: 'coach-approved',
  body: z.object({
    // A message that carries a picture or a clip has no words, so the text is
    // optional: one of the two has to be there.
    body: z.string().trim().max(2000).default(''),
    attachment_url: z.string().trim().max(500).optional(),
    attachment_type: z.enum(['image', 'video', 'audio']).optional(),
    // A recorded note's own length. The player cannot always read it from a
    // URL, so the sender stores the seconds it measured.
    attachment_duration_s: z.coerce.number().int().min(0).max(3600).optional(),
  }).refine((value) => value.body.length > 0 || (value.attachment_url?.length ?? 0) > 0, {
    message: 'A message needs words or a file',
    path: ['body'],
  }),
  handler: async ({ params, body, user }: Ctx) => {
    await assertCoachOwnsClient(user!.id, params.clientId);
    const row = await one<any>(
      `insert into api.chat_messages (client_id, coach_id, sender_id, body, attachment_url, attachment_type, attachment_duration_s)
       values ($1,$2,$3,$4,$5,$6,$7) returning *`,
      [params.clientId, user!.id, user!.id, body.body, body.attachment_url ?? null, body.attachment_type ?? null, body.attachment_duration_s ?? null],
    );
    await notify({
      userId: params.clientId,
      kind: 'chat.message',
      title: 'رسالة جديدة من مدربك',
      body: body.body.slice(0, 140),
      data: { coach_id: user!.id, message_id: row.id },
    });
    // The coach's other device, and his open stream, hear it at once.
    await announceChatMessage({
      clientId: params.clientId,
      coachId: user!.id,
      messageId: row.id,
      message: row,
    });
    return { message: row };
  },
});

route({
  method: 'delete',
  path: '/api/coach/chat/:clientId/:messageId',
  tag: 'Coach',
  summary: 'Delete a message, for me or for both sides',
  description: 'for_me hides it from my thread only. everyone takes it back from both: the words and the file go, and the other side sees that a message was deleted.',
  auth: 'coach-approved',
  query: z.object({ scope: z.enum(['me', 'everyone']).default('me') }),
  handler: async ({ params, query, user }: Ctx) => {
    await assertCoachOwnsClient(user!.id, params.clientId);
    const row = await one<any>(
      `select * from api.chat_messages where id = $1 and client_id = $2 and coach_id = $3`,
      [params.messageId, params.clientId, user!.id],
    );
    if (!row) throw notFound('No such message in this thread');
    if (query.scope === 'me') {
      await q(
        `insert into api.chat_message_hides (message_id, user_id) values ($1, $2)
         on conflict do nothing`,
        [row.id, user!.id],
      );
      return { status: 'hidden', id: row.id };
    }
    if (row.sender_id !== user!.id) {
      throw forbidden('Only the sender can delete a message for both sides.', 'not_sender');
    }
    const updated = await one<any>(
      `update api.chat_messages
          set body = '', attachment_url = null, attachment_type = null,
              attachment_duration_s = null, deleted_at = now(), deleted_by = $2
        where id = $1 returning *`,
      [row.id, user!.id],
    );
    await dropUploadFor(row.attachment_url, user!.id);
    return { status: 'deleted', message: updated };
  },
});

/* ------------------------------ money ------------------------------ */

route({
  method: 'get',
  path: '/api/coach/subscriptions',
  tag: 'Coach',
  summary: 'Subscriptions my clients hold',
  auth: 'coach-approved',
  handler: async ({ user }: Ctx) => {
    const items = await q<any>(
      `select s.id, s.status, s.started_at, s.current_period_end, u.full_name as client_name, u.email as client_email,
              p.name as plan_name, p.price_cents, p.currency
         from api.subscriptions s join api.users u on u.id = s.client_id join api.plans p on p.id = s.plan_id
        where s.coach_id = $1 order by s.created_at desc`,
      [user!.id],
    );
    return { items };
  },
});

route({
  method: 'get',
  path: '/api/coach/earnings',
  tag: 'Coach',
  summary: 'My gross, the platform commission, and my net',
  auth: 'coach-approved',
  handler: async ({ user }: Ctx) => {
    const rates = await commission();
    const coach = await one<any>(`select commission_percent from api.coaches where user_id = $1`, [user!.id]);
    // What a coach earns is what his clients pay him. His own subscription to
    // the platform is his cost, not his income, so it is not in this number.
    // His rate is his own where the admin set one, otherwise the admin's
    // client-payment rate; the coach-subscription rate never applies to him.
    const percent = commissionPercent(rates, coach?.commission_percent === null || coach?.commission_percent === undefined ? null : Number(coach.commission_percent));
    const totals = await one<any>(
      `select coalesce(sum(amount_cents),0)::bigint as gross_cents, count(*)::int as payments
         from api.payments where coach_id = $1 and status = 'paid' and kind = 'client_payment'`,
      [user!.id],
    );
    const gross = Number(totals?.gross_cents ?? 0);
    const share = splitPayment(gross, percent);
    const monthly = await q<any>(
      `select to_char(date_trunc('month', created_at), 'YYYY-MM') as month,
              coalesce(sum(amount_cents),0)::bigint as gross_cents, count(*)::int as payments
         from api.payments where coach_id = $1 and status = 'paid' and kind = 'client_payment' group by 1 order by 1 desc limit 12`,
      [user!.id],
    );
    return {
      commission_percent: percent,
      currency: 'EGP',
      gross_cents: gross,
      commission_cents: share.platform_cents,
      net_cents: share.net_cents,
      payments: Number(totals?.payments ?? 0),
      monthly,
    };
  },
});

route({
  method: 'get',
  path: '/api/coach/home',
  tag: 'Coach',
  summary: 'Everything the coach home screen shows',
  auth: 'coach-approved',
  handler: async ({ user }: Ctx) => {
    const clients = await one<any>(
      `select count(*) filter (where status in ('active','past_due'))::int as active,
              count(distinct client_id)::int as total
         from api.subscriptions where coach_id = $1`,
      [user!.id],
    );
    // Adherence is what the server counted, never a number the app made up:
    // completed sessions over every session booked in the last 30 days, and
    // zero when nothing was booked at all.
    const adherence = await one<any>(
      `select count(*) filter (where status = 'completed')::int as done,
              count(*)::int as assigned
         from api.sessions
        where coach_id = $1 and status <> 'canceled'
          and starts_at >= now() - interval '30 days' and starts_at <= now()`,
      [user!.id],
    );
    // The day's booked time, from the same rows the list draws.
    const booked = await one<any>(
      `select coalesce(sum(extract(epoch from (ends_at - starts_at))), 0)::int as seconds
         from api.sessions
        where coach_id = $1 and (starts_at at time zone 'Africa/Cairo')::date = (now() at time zone 'Africa/Cairo')::date and status = 'scheduled'`,
      [user!.id],
    );
    const pending = await one<any>(
      `select count(*)::int as pending from api.subscriptions where coach_id = $1 and status = 'pending'`,
      [user!.id],
    );
    // The home screen draws a session row from exactly these fields, so the
    // payload carries them all rather than making the app invent the rest.
    const sessionColumns = `s.id, s.client_id, s.title, s.starts_at, s.ends_at, s.status, s.workout_id,
              null::uuid as program_id, null::text as program_title, u.full_name as client_name`;
    const todaySessions = await q<any>(
      `select ${sessionColumns}
         from api.sessions s
         join api.users u on u.id = s.client_id
        where s.coach_id = $1 and (s.starts_at at time zone 'Africa/Cairo')::date = (now() at time zone 'Africa/Cairo')::date and s.status = 'scheduled'
        order by s.starts_at`,
      [user!.id],
    );
    const nextSession = await one<any>(
      `select ${sessionColumns}
         from api.sessions s
         join api.users u on u.id = s.client_id
        where s.coach_id = $1 and s.status in ('scheduled','in_progress') and s.starts_at > now()
        order by s.starts_at
        limit 1`,
      [user!.id],
    );
    const meals = await one<{ count: string }>(
      `select count(*)::text as count from api.meals where coach_id = $1`,
      [user!.id],
    );
    const unread = await one<{ count: string }>(
      `select count(*)::text as count from api.chat_messages where coach_id = $1 and sender_id <> $1 and read_at is null`,
      [user!.id],
    );
    const formChecks = await one<{ count: string }>(
      `select count(*)::text as count from api.form_checks where coach_id = $1 and status = 'pending'`,
      [user!.id],
    );
    const plans = await one<{ count: string }>(`select count(*)::text as count from api.plans where coach_id = $1`, [user!.id]);
    const activePlans = await one<{ count: string }>(
      `select count(*)::text as count from api.plans where coach_id = $1 and is_active`,
      [user!.id],
    );
    const paid = await one<any>(
      `select coalesce(sum(amount_cents),0)::bigint as gross_cents, count(*)::int as payments,
              coalesce(min(currency),'EGP') as currency
         from api.payments
        where coach_id = $1 and status = 'paid' and kind = 'client_payment'
          and created_at >= date_trunc('month', now())`,
      [user!.id],
    );
    return {
      clients: {
        active: Number(clients?.active ?? 0),
        total: Number(clients?.total ?? 0),
      },
      adherence_pct: Number(adherence?.assigned ?? 0) > 0
        ? Math.round((Number(adherence.done) * 100) / Number(adherence.assigned))
        : 0,
      adherence_window_days: 30,
      estimated_minutes: Math.round(Number(booked?.seconds ?? 0) / 60),
      active_plans: Number(activePlans?.count ?? 0),
      pending_subscriptions: Number(pending?.pending ?? 0),
      today_sessions: todaySessions,
      next_session: nextSession,
      meals_in_library: Number(meals?.count ?? 0),
      unread_messages: Number(unread?.count ?? 0),
      form_checks_waiting: Number(formChecks?.count ?? 0),
      plans: Number(plans?.count ?? 0),
      paid_this_month: {
        gross_cents: Number(paid?.gross_cents ?? 0),
        payments: Number(paid?.payments ?? 0),
        currency: paid?.currency ?? 'EGP',
      },
    };
  },
});

route({
  method: 'get',
  path: '/api/coach/payments',
  tag: 'Coach',
  summary: 'Payments on my subscriptions',
  auth: 'coach-approved',
  query: z.object({
    page: z.coerce.number().int().min(1).optional(),
    limit: z.coerce.number().int().min(1).max(200).optional(),
  }),
  handler: async ({ query, user }: Ctx) => {
    const { page, limit, offset } = pagination(query);
    const total = await scalar<number>(`select count(*)::int from api.payments p where p.coach_id = $1`, [user!.id]);
    const items = await q<any>(
      `select p.id, p.amount_cents, p.currency, p.status, p.created_at,
              p.client_id, u.full_name as client_name
         from api.payments p left join api.users u on u.id = p.client_id
        where p.coach_id = $1 order by p.created_at desc limit ${limit} offset ${offset}`,
      [user!.id],
    );
    return list(items, Number(total ?? items.length), page, limit);
  },
});

route({
  method: 'get',
  path: '/api/coach/conversations',
  tag: 'Coach',
  summary: 'Conversations list: last message and unread count per client',
  auth: 'coach-approved',
  query: z.object({
    page: z.coerce.number().int().min(1).optional(),
    limit: z.coerce.number().int().min(1).max(100).optional(),
  }),
  handler: async ({ query, user }: Ctx) => {
    const { page, limit, offset } = pagination(query);
    const total = await scalar<number>(
      `select count(distinct m.client_id)::int from api.chat_messages m where m.coach_id = $1`,
      [user!.id],
    );
    const items = await q<any>(
      `select m.client_id, u.full_name as client_name, u.avatar_url,
              (array_agg(m.body order by m.created_at desc))[1] as last_message,
              max(m.created_at) as last_at,
              count(*) filter (where m.sender_id <> $1 and m.read_at is null)::int as unread
         from api.chat_messages m join api.users u on u.id = m.client_id
        where m.coach_id = $1
        group by m.client_id, u.full_name, u.avatar_url
        order by last_at desc limit ${limit} offset ${offset}`,
      [user!.id],
    );
    return list(items, Number(total ?? items.length), page, limit);
  },
});
