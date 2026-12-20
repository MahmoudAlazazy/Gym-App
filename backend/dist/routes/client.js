"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
const zod_1 = require("zod");
const db_1 = require("../db");
const util_1 = require("../util");
const http_1 = require("../http");
const domain_1 = require("../domain");
const notify_1 = require("../notify");
/// A file a deleted message carried is not kept. Only a URL this API served is
/// touched: anything else belongs to someone else and is left alone.
async function dropUploadFor(url) {
    if (!url)
        return;
    const match = /\/uploads\/([0-9a-f-]{36})$/i.exec(url);
    if (!match)
        return;
    await (0, db_1.q)(`delete from api.uploads where id = $1`, [match[1]]);
}
const uuid = zod_1.z.string().uuid();
/* ------------------------------ home ------------------------------ */
(0, http_1.route)({
    method: 'get',
    path: '/api/client/home',
    tag: 'Client',
    summary: 'Everything the home screen needs in one call: summary, coach card, week ring and the logged sets behind its energy estimate',
    auth: 'client',
    handler: async ({ user }) => {
        const coachId = await (0, domain_1.myCoachId)(user.id);
        const subscription = coachId
            ? await (0, db_1.one)(`select s.id, s.status, s.started_at, s.current_period_end, s.coach_id, u.full_name as coach_name, p.name as plan_name
             from api.subscriptions s join api.users u on u.id = s.coach_id join api.plans p on p.id = s.plan_id
            where s.client_id = $1 and s.status in ('active','past_due','pending') order by s.created_at desc limit 1`, [user.id])
            : null;
        const todayWorkout = await (0, db_1.one)(`select a.id, a.status, a.scheduled_for, w.id as workout_id, w.title, w.name_ar as title_ar,
              w.duration_minutes, w.level,
              (select count(*)::int from api.workout_exercises we where we.workout_id = w.id) as exercise_count
         from api.workout_assignments a join api.workouts w on w.id = a.workout_id
        where a.client_id = $1 and a.scheduled_for = current_date
        order by a.created_at desc limit 1`, [user.id]);
        // The session itself, not a count of it: the home screen lists the
        // exercises and names the muscles they train. Both come from the workout the
        // coach assigned, so nothing on that screen is typed in the app.
        const todayExercises = todayWorkout
            ? await (0, db_1.q)(`select we.id, we.name, we.sets, we.reps, we.target_muscle,
                  ec.name_ar, ec.media_path, ec.media_clip_path
             from api.workout_exercises we
             left join api.exercise_catalogue ec on ec.id::text = we.catalogue_id::text
            where we.workout_id = $1
            order by we.position_index, we.created_at`, [todayWorkout.workout_id])
            : [];
        const focus = [...new Set(todayExercises.map((e) => e.target_muscle).filter(Boolean))];
        // The dots under the hero count the sessions of this week and point at
        // today's, so they are the week's real assignments rather than decoration.
        const weekWorkouts = await (0, db_1.q)(`select a.id, a.scheduled_for, a.status, w.title, w.name_ar as title_ar
         from api.workout_assignments a join api.workouts w on w.id = a.workout_id
        where a.client_id = $1
          and a.scheduled_for >= date_trunc('week', current_date)::date
          and a.scheduled_for < (date_trunc('week', current_date) + interval '7 days')::date
        order by a.scheduled_for`, [user.id]);
        const mealsToday = await (0, db_1.one)(`select coalesce(sum(energy_kcal),0)::float as kcal, coalesce(sum(protein_g),0)::float as protein_g,
              coalesce(sum(carb_g),0)::float as carb_g, coalesce(sum(fat_g),0)::float as fat_g, count(*)::int as entries
         from api.meal_entries where client_id = $1 and eaten_on = current_date`, [user.id]);
        const target = await (0, db_1.one)(`select * from api.nutrition_targets where client_id = $1 and approved_at is not null order by effective_from desc, created_at desc limit 1`, [user.id]);
        const unread = await (0, db_1.one)(`select count(*)::text as count from api.chat_messages
        where client_id = $1 and sender_id <> $1 and read_at is null`, [user.id]);
        const upcoming = await (0, db_1.q)(`select id, title, starts_at, ends_at, status from api.sessions
        where client_id = $1 and starts_at >= now() and status = 'scheduled' order by starts_at limit 3`, [user.id]);
        // What the home screen draws beyond the summary: who the client is, who his
        // coach is, and the week ring. The ring's active-energy number is deliberately
        // not computed here - the app owns that estimate - so the logged sets travel
        // with their session windows and exercise category instead.
        const me = await (0, db_1.one)(`select u.full_name, u.avatar_url,
              (select weight_kg from api.goal_profiles g where g.client_id = u.id order by created_at desc limit 1) as weight_kg
         from api.users u where u.id = $1`, [user.id]);
        const coachCard = coachId
            ? await (0, db_1.one)(`select c.user_id as id, u.full_name as name, c.headline, u.avatar_url
             from api.coaches c join api.users u on u.id = c.user_id where c.user_id = $1`, [coachId])
            : null;
        const week = await (0, db_1.one)(`with days as (
         select distinct completed_at::date as day from api.workout_logs
          where client_id = $1 and completed_at >= current_date - interval '30 days'
       ), this_week as (
         select count(*)::int as n from days where day >= date_trunc('week', current_date)::date
       ), anchor as (
         -- A streak is not broken by a day that has not finished yet: count
         -- back from today when today is logged, otherwise from yesterday.
         select case when exists (select 1 from days where day = current_date)
                     then current_date else current_date - 1 end as day
       ), streak as (
         select count(*)::int as n
           from (select day, row_number() over (order by day desc) as rn from days) s, anchor
          where s.day = anchor.day - (s.rn - 1)::int
       )
       select (select n from this_week) as completed_days,
              (select n from streak) as streak_days,
              (select days_per_week from api.goal_profiles where client_id = $1 order by created_at desc limit 1) as target_days`, [user.id]);
        const loggedSets = await (0, db_1.q)(`select l.assignment_id, a.workout_id, a.scheduled_for, l.exercise_id,
              ec.category, l.set_number, l.reps, l.weight_kg, l.rpe, l.completed_at
         from api.workout_logs l
         join api.workout_assignments a on a.id = l.assignment_id
         left join api.workout_exercises we on we.id = l.exercise_id
         left join api.exercise_catalogue ec on ec.id = we.catalogue_id
        where l.client_id = $1 and l.completed_at >= date_trunc('week', current_date)
        order by l.completed_at`, [user.id]);
        return {
            client: { full_name: me?.full_name ?? null, avatar_url: me?.avatar_url ?? null, weight_kg: me?.weight_kg ?? null },
            coach_card: coachCard,
            week: {
                completed_days: Number(week?.completed_days ?? 0),
                streak_days: Number(week?.streak_days ?? 0),
                target_days: week?.target_days ?? null,
            },
            logged_sets: loggedSets,
            subscription,
            has_coach: !!coachId,
            today_workout: todayWorkout
                ? { ...todayWorkout, exercises: todayExercises, focus }
                : null,
            week_workouts: weekWorkouts,
            meals_today: mealsToday,
            nutrition_target: target,
            unread_messages: Number(unread?.count ?? 0),
            upcoming_sessions: upcoming,
            needs_questionnaire: !(await (0, db_1.one)(`select 1 from api.goal_profiles where client_id = $1 limit 1`, [user.id])),
        };
    },
});
/* ------------------------------ coach directory ------------------------------ */
(0, http_1.route)({
    method: 'get',
    path: '/api/client/coaches',
    tag: 'Client',
    summary: 'Browse coaches',
    auth: 'client',
    query: zod_1.z.object({
        q: zod_1.z.string().trim().max(80).optional(),
        city: zod_1.z.string().trim().max(80).optional(),
        specialty: zod_1.z.string().trim().max(80).optional(),
        page: zod_1.z.coerce.number().int().min(1).default(1),
        limit: zod_1.z.coerce.number().int().min(1).max(50).default(20),
    }),
    handler: async ({ query, user }) => {
        const { page, limit, offset } = (0, util_1.pagination)(query);
        const where = [`c.is_listed`, `c.approval_status = 'approved'`, `u.status = 'active'`, `u.deleted_at is null`];
        const params = [];
        if (query.q) {
            params.push(`%${query.q}%`);
            where.push(`(u.full_name ilike $${params.length} or c.headline ilike $${params.length} or c.specialty ilike $${params.length})`);
        }
        if (query.city) {
            params.push(query.city);
            where.push(`c.city = $${params.length}`);
        }
        if (query.specialty) {
            params.push(query.specialty);
            where.push(`c.specialty = $${params.length}`);
        }
        const clause = `where ${where.join(' and ')}`;
        const total = await (0, db_1.one)(`select count(*)::text as count from api.coaches c join api.users u on u.id = c.user_id ${clause}`, params);
        // The head count is counted from the subscriptions that are active now, not
        // read off the coaches row: the stored number is only refreshed when an
        // admin approves or rejects, so a client who cancels would leave it high.
        // Who he is subscribed to, read from the subscription that is active now,
        // so the badge is there the day it starts and gone the day it ends. The
        // client id rides as the last parameter so the count query above keeps the
        // filter parameters to itself.
        const itemParams = [...params, user.id];
        const me = `$${itemParams.length}`;
        const subscribed = `exists (select 1 from api.subscriptions s3
                                  where s3.client_id = ${me} and s3.coach_id = c.user_id
                                    and s3.status = 'active')`;
        const items = await (0, db_1.q)(`select c.user_id as id, u.full_name, c.headline, c.bio, c.specialty, c.city, c.years_experience,
              c.rating, c.reviews_count, ac.n as clients_count, c.cover_url, u.avatar_url,
              ${subscribed} as is_subscribed,
              (select round(nullif(count(*), 0)::numeric / 4, 1)::float8 from api.sessions s
                where s.coach_id = c.user_id and s.status = 'completed'
                  and s.starts_at >= now() - interval '28 days') as sessions_per_week,
              (select min(price_cents) from api.plans p where p.coach_id = c.user_id and p.is_active) as from_price_cents
         from api.coaches c join api.users u on u.id = c.user_id
         left join lateral (
           select count(*)::int as n from api.subscriptions s
            where s.coach_id = c.user_id and s.status = 'active'
         ) ac on true
         ${clause}
        order by ${subscribed} desc, c.rating desc, ac.n desc limit ${limit} offset ${offset}`, itemParams);
        return (0, util_1.list)(items, Number(total?.count ?? 0), page, limit);
    },
});
(0, http_1.route)({
    method: 'get',
    path: '/api/client/coaches/:id',
    tag: 'Client',
    summary: 'One coach profile',
    auth: 'client',
    handler: async ({ params }) => {
        const row = await (0, db_1.one)(`select c.user_id as id, u.full_name, u.avatar_url, c.headline, c.bio, c.specialty, c.city,
              c.years_experience, c.rating, c.reviews_count, c.cover_url,
              (select count(*)::int from api.subscriptions s
                where s.coach_id = c.user_id and s.status = 'active') as clients_count,
              -- What he actually runs: sessions he completed in the last four
              -- weeks, per week. Null when he has never completed one, so the
              -- screen can leave the card out instead of printing a zero.
              (select round(nullif(count(*), 0)::numeric / 4, 1)::float8 from api.sessions s
                where s.coach_id = c.user_id and s.status = 'completed'
                  and s.starts_at >= now() - interval '28 days') as sessions_per_week
         from api.coaches c join api.users u on u.id = c.user_id
        where c.user_id = $1 and c.approval_status = 'approved' and c.is_listed`, [params.id]);
        if (!row)
            throw (0, util_1.notFound)('No such coach');
        const plans = await (0, db_1.q)(
        // On sale means approved and active: a tier the admin has not passed yet is
        // not something a client can buy.
        `select id, name, name_ar, description, price_cents, currency, interval_months, sessions_per_month, features, features_ar
         from api.plans where coach_id = $1 and is_active and review_status = 'approved'
        order by sort_order, price_cents`, [params.id]);
        return { coach: row, plans };
    },
});
(0, http_1.route)({
    method: 'get',
    path: '/api/client/coaches/:id/plans',
    tag: 'Client',
    summary: 'Plans a coach sells',
    auth: 'client',
    handler: async ({ params }) => {
        const items = await (0, db_1.q)(
        // On sale means approved and active, in both places this list is served
        // from: a tier the admin has not passed is not something a client can buy.
        `select id, name, name_ar, description, price_cents, currency, interval_months, sessions_per_month, features, features_ar
         from api.plans where coach_id = $1 and is_active and review_status = 'approved'
        order by sort_order, price_cents`, [params.id]);
        return { items };
    },
});
/* ------------------------------ subscriptions ------------------------------ */
(0, http_1.route)({
    method: 'post',
    path: '/api/client/subscriptions',
    tag: 'Client',
    summary: 'Subscribe to a coach plan by sending a transfer receipt',
    description: 'Creates a `pending` subscription. An admin reviews the receipt and activates it.',
    auth: 'client',
    body: zod_1.z.object({ plan_id: uuid, receipt_url: zod_1.z.string().trim().max(500).optional() }),
    responses: { '409': 'Already subscribed or waiting for review' },
    handler: async ({ body, user }) => {
        const plan = await (0, db_1.one)(`select * from api.plans where id = $1 and is_active and review_status = 'approved'`, [body.plan_id]);
        if (!plan)
            throw (0, util_1.notFound)('No such active plan');
        const open = await (0, db_1.one)(`select id, status from api.subscriptions where client_id = $1 and status in ('pending','active','past_due') limit 1`, [user.id]);
        if (open)
            throw (0, util_1.conflict)(`You already have a ${open.status} subscription.`, 'subscription_exists');
        const row = await (0, db_1.one)(`insert into api.subscriptions (client_id, coach_id, plan_id, status, receipt_url)
       values ($1,$2,$3,'pending',$4) returning *`, [user.id, plan.coach_id, plan.id, body.receipt_url ?? null]);
        return {
            subscription: row,
            message: 'Receipt received. An admin reviews it; you are not a member until it is approved.',
            amount_cents: plan.price_cents,
            currency: plan.currency,
        };
    },
});
(0, http_1.route)({
    method: 'get',
    path: '/api/client/subscriptions',
    tag: 'Client',
    summary: 'My subscriptions',
    auth: 'client',
    handler: async ({ user }) => {
        const items = await (0, db_1.q)(`select s.id, s.status, s.started_at, s.current_period_end, s.canceled_at, s.receipt_url, s.created_at,
              p.name as plan_name, p.price_cents, p.currency, p.interval_months,
              u.full_name as coach_name, u.avatar_url as coach_avatar_url, s.coach_id
         from api.subscriptions s join api.plans p on p.id = s.plan_id join api.users u on u.id = s.coach_id
        where s.client_id = $1 order by s.created_at desc`, [user.id]);
        return { items };
    },
});
(0, http_1.route)({
    method: 'post',
    path: '/api/client/subscriptions/:id/cancel',
    tag: 'Client',
    summary: 'Cancel my subscription',
    auth: 'client',
    handler: async ({ params, user }) => {
        const row = await (0, db_1.one)(`update api.subscriptions set status = 'canceled', canceled_at = now(), updated_at = now()
        where id = $1 and client_id = $2 and status in ('pending','active','past_due') returning *`, [params.id, user.id]);
        if (!row)
            throw (0, util_1.notFound)('No open subscription with that id');
        return { subscription: row };
    },
});
/* ------------------------------ questionnaire + targets ------------------------------ */
(0, http_1.route)({
    method: 'get',
    path: '/api/client/goal-profile',
    tag: 'Client',
    summary: 'My latest questionnaire answers',
    auth: 'client',
    handler: async ({ user }) => {
        const items = await (0, db_1.q)(`select * from api.goal_profiles where client_id = $1 order by created_at desc limit 5`, [user.id]);
        return { latest: items[0] ?? null, history: items };
    },
});
(0, http_1.route)({
    method: 'post',
    path: '/api/client/goal-profile',
    tag: 'Client',
    summary: 'Submit the questionnaire (goal, weight, height, training days)',
    auth: 'client',
    // The questionnaire is answered a step at a time and saved as it goes, so
    // only the goal is required: the body numbers arrive on a later step, and the
    // suggested target is worked out on the save that brings them.
    body: zod_1.z.object({
        goal: zod_1.z.enum(['lose_fat', 'build_muscle', 'maintain', 'recomp']),
        weight_kg: zod_1.z.coerce.number().min(25).max(300).optional(),
        height_cm: zod_1.z.coerce.number().min(100).max(250).optional(),
        age: zod_1.z.coerce.number().int().min(12).max(90).optional(),
        days_per_week: zod_1.z.coerce.number().int().min(1).max(7).optional(),
        activity: zod_1.z.enum(['sedentary', 'light', 'moderate', 'high', 'athlete']).default('moderate'),
        injuries: zod_1.z.array(zod_1.z.string().trim().min(2).max(60)).max(20).default([]),
        place: zod_1.z.enum(['gym', 'home', 'outdoors']).optional(),
        experience_level: zod_1.z.enum(['beginner', 'intermediate', 'advanced']).optional(),
        notes: zod_1.z.string().trim().max(1000).optional(),
    }),
    handler: async ({ body, user }) => {
        const row = await (0, db_1.one)(`insert into api.goal_profiles
         (client_id, goal, weight_kg, height_cm, age, days_per_week, activity, injuries, place, experience_level, notes)
       values ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11) returning *`, [
            user.id,
            body.goal,
            body.weight_kg ?? null,
            body.height_cm ?? null,
            body.age ?? null,
            body.days_per_week ?? null,
            body.activity,
            body.injuries,
            body.place ?? null,
            body.experience_level ?? null,
            body.notes ?? null,
        ]);
        // A suggested target the coach can approve or change (Mifflin-St Jeor +
        // activity + goal). Without the body numbers there is nothing to work out,
        // and a draft step is still saved.
        if (body.weight_kg == null || body.height_cm == null || body.days_per_week == null) {
            return { profile: row, suggested_target: null, message: 'Saved. The rest of the questionnaire comes next.' };
        }
        const weight = body.weight_kg;
        const height = body.height_cm;
        const age = body.age ?? 25;
        const bmr = 10 * weight + 6.25 * height - 5 * age + 5;
        const activityFactor = { sedentary: 1.2, light: 1.375, moderate: 1.55, high: 1.725, athlete: 1.9 };
        let kcal = bmr * (activityFactor[body.activity] ?? 1.55);
        if (body.goal === 'lose_fat')
            kcal -= 400;
        if (body.goal === 'build_muscle')
            kcal += 300;
        const protein = Math.round(weight * (body.goal === 'build_muscle' ? 2.0 : 1.8));
        const fat = Math.round((kcal * 0.25) / 9);
        const carb = Math.round((kcal - protein * 4 - fat * 9) / 4);
        const suggested = await (0, db_1.one)(`insert into api.nutrition_targets (client_id, coach_id, energy_kcal, protein_g, carb_g, fat_g, source)
       values ($1,$2,$3,$4,$5,$6,'suggested') returning *`, [user.id, await (0, domain_1.myCoachId)(user.id), Math.round(kcal), protein, carb, fat]);
        return { profile: row, suggested_target: suggested, message: 'Saved. Your coach reviews the suggested numbers before they count.' };
    },
});
(0, http_1.route)({
    method: 'get',
    path: '/api/client/targets',
    tag: 'Client',
    summary: 'My approved nutrition targets',
    auth: 'client',
    handler: async ({ user }) => {
        // With a coach, the numbers are his: the client reads them and nothing else.
        // Without one, the client is on his own and the app's suggestion is his to
        // accept, so only a target he accepted himself counts.
        const coachId = await (0, domain_1.myCoachId)(user.id);
        const approved = await (0, db_1.one)(coachId
            ? `select t.*, u.full_name as set_by_name
             from api.nutrition_targets t
             left join api.users u on u.id = t.approved_by
            where t.client_id = $1 and t.approved_at is not null and t.source = 'coach'
            order by t.effective_from desc, t.created_at desc limit 1`
            : `select t.*, u.full_name as set_by_name
             from api.nutrition_targets t
             left join api.users u on u.id = t.approved_by
            where t.client_id = $1 and t.approved_at is not null and t.source = 'client'
            order by t.effective_from desc, t.created_at desc limit 1`, [user.id]);
        const suggested = await (0, db_1.one)(`select * from api.nutrition_targets
        where client_id = $1 and approved_at is null
          and ($2::timestamptz is null or created_at > $2::timestamptz)
        order by created_at desc limit 1`, [user.id, approved?.created_at ?? null]);
        const coach = coachId
            ? await (0, db_1.one)(`select u.full_name from api.coaches c join api.users u on u.id = c.user_id where c.user_id = $1`, [coachId])
            : null;
        return {
            has_coach: Boolean(coachId),
            coach_name: coach?.full_name ?? null,
            approved,
            waiting_for_coach: suggested,
            can_set_own: !coachId,
        };
    },
});
(0, http_1.route)({
    method: 'post',
    path: '/api/client/targets',
    tag: 'Client',
    summary: 'Suggest nutrition targets for my coach to approve',
    description: 'The numbers are stored unapproved: they are a suggestion, and only a coach approval makes them the target.',
    auth: 'client',
    body: zod_1.z.object({
        energy_kcal: zod_1.z.coerce.number().min(500).max(8000),
        protein_g: zod_1.z.coerce.number().min(0).max(500),
        carb_g: zod_1.z.coerce.number().min(0).max(1000),
        fat_g: zod_1.z.coerce.number().min(0).max(400),
        fibre_g: zod_1.z.coerce.number().min(0).max(200).optional(),
        inputs: zod_1.z
            .object({
            weight_kg: zod_1.z.coerce.number().min(20).max(400).optional(),
            goal: zod_1.z.string().trim().max(40).optional(),
            days_per_week: zod_1.z.coerce.number().int().min(0).max(7).optional(),
            height_cm: zod_1.z.coerce.number().min(80).max(260).optional(),
            age: zod_1.z.coerce.number().int().min(10).max(100).optional(),
            used_fallback_weight: zod_1.z.boolean().optional(),
        })
            .optional(),
    }),
    handler: async ({ body, user }) => {
        const coachId = await (0, domain_1.myCoachId)(user.id);
        if (!coachId)
            throw (0, util_1.badRequest)('You have no coach yet, so there is nobody to approve a target.');
        const row = await (0, db_1.one)(`insert into api.nutrition_targets
         (client_id, coach_id, effective_from, energy_kcal, protein_g, carb_g, fat_g, fibre_g, source, inputs)
       values ($1,$2,$3,$4,$5,$6,$7,$8,'suggested',$9) returning *`, [
            user.id,
            coachId,
            (0, util_1.today)(),
            body.energy_kcal,
            body.protein_g,
            body.carb_g,
            body.fat_g,
            body.fibre_g ?? null,
            body.inputs ? JSON.stringify(body.inputs) : null,
        ]);
        return { target: row, message: 'Suggestion sent. It becomes your target when your coach approves it.' };
    },
});
(0, http_1.route)({
    method: 'post',
    path: '/api/client/targets/accept',
    tag: 'Client',
    summary: 'Accept these numbers as my target',
    description: 'The client accepts the numbers on his screen, the suggested ones or the ones he adjusted. The row is approved for him and marked source client, so the coach can see this was not his approval; a later change from the coach replaces it.',
    auth: 'client',
    body: zod_1.z.object({
        energy_kcal: zod_1.z.coerce.number().min(500).max(8000),
        protein_g: zod_1.z.coerce.number().min(0).max(500),
        carb_g: zod_1.z.coerce.number().min(0).max(1000),
        fat_g: zod_1.z.coerce.number().min(0).max(400),
        fibre_g: zod_1.z.coerce.number().min(0).max(200).optional(),
        inputs: zod_1.z
            .object({
            weight_kg: zod_1.z.coerce.number().min(20).max(400).optional(),
            goal: zod_1.z.string().trim().max(40).optional(),
            days_per_week: zod_1.z.coerce.number().int().min(0).max(7).optional(),
            height_cm: zod_1.z.coerce.number().min(80).max(260).optional(),
            age: zod_1.z.coerce.number().int().min(10).max(100).optional(),
            used_fallback_weight: zod_1.z.boolean().optional(),
        })
            .optional(),
    }),
    handler: async ({ body, user }) => {
        const coachId = await (0, domain_1.myCoachId)(user.id);
        if (coachId)
            throw (0, util_1.badRequest)('Your coach sets your targets. Accepting your own is only for a client with no coach.');
        const row = await (0, db_1.one)(`insert into api.nutrition_targets
         (client_id, coach_id, effective_from, energy_kcal, protein_g, carb_g, fat_g, fibre_g, source, approved_at, approved_by, inputs)
       values ($1,$2,$3,$4,$5,$6,$7,$8,'client',now(),$1,$9) returning *`, [
            user.id,
            null,
            (0, util_1.today)(),
            body.energy_kcal,
            body.protein_g,
            body.carb_g,
            body.fat_g,
            body.fibre_g ?? null,
            body.inputs ? JSON.stringify(body.inputs) : null,
        ]);
        await (0, util_1.audit)({
            actorId: user.id,
            actorEmail: user.email,
            action: 'target.accept',
            entity: 'nutrition_target',
            entityId: row.id,
            details: { energy_kcal: body.energy_kcal, protein_g: body.protein_g, carb_g: body.carb_g, fat_g: body.fat_g },
        });
        return { target: row, message: 'Saved as your target.' };
    },
});
/* ------------------------------ programme + workouts ------------------------------ */
(0, http_1.route)({
    method: 'get',
    path: '/api/client/program',
    tag: 'Client',
    summary: 'The programme I was sent: current week, coach name, and that week\'s days with their assignment status',
    auth: 'client',
    handler: async ({ user }) => {
        // Shaped for the plan screen: the programme the client was actually sent,
        // which week of it he is in today, the coach's name, and that week's days
        // with their assignment status. The app no longer has to work the week out
        // from a sent_at it cannot see.
        const assignment = await (0, db_1.one)(`select program_id, created_at from api.workout_assignments
        where client_id = $1 and program_id is not null order by created_at desc limit 1`, [user.id]);
        // Fall back to the client's own active programme: assignments created before
        // program_id existed carry no link, and the plan screen still has to open.
        const program = assignment
            ? await (0, db_1.one)(`select p.id, p.title, p.title_ar, p.weeks, p.coach_id, p.created_at, u.full_name as coach_name
             from api.training_programs p left join api.users u on u.id = p.coach_id
            where p.id = $1`, [assignment.program_id])
            : await (0, db_1.one)(`select p.id, p.title, p.title_ar, p.weeks, p.coach_id, p.created_at, u.full_name as coach_name
             from api.training_programs p left join api.users u on u.id = p.coach_id
            where p.client_id = $1 and p.is_active order by p.created_at desc limit 1`, [user.id]);
        // His own workouts for this week, the ones he built himself. They sit on the
        // same screen as the coach's plan, so they come back with the same shape
        // and the screen decides how to draw them.
        const ownDays = await (0, db_1.q)(`select a.id as assignment_id, to_char(a.scheduled_for, 'YYYY-MM-DD') as scheduled_for,
              a.status as assignment_status,
              w.id as workout_id, w.title as workout_title, w.name_ar as workout_title_ar,
              w.level, w.duration_minutes,
              (select count(*)::int from api.workout_exercises we where we.workout_id = w.id) as exercise_count
         from api.workout_assignments a join api.workouts w on w.id = a.workout_id
        where a.client_id = $1 and w.created_by = $1 and w.archived_at is null
          and a.scheduled_for >= date_trunc('week', current_date)::date
          and a.scheduled_for < date_trunc('week', current_date)::date + 7
        order by a.scheduled_for`, [user.id]);
        if (!program) {
            // No coach plan at all: the week is whatever he made himself, and the
            // screen offers him the builder when that is empty too.
            return { program: null, week_index: 1, weeks: 1, own: true, days: [], own_days: ownDays };
        }
        const weeks = Number(program.weeks ?? 4) || 4;
        const sentAtRaw = assignment ? assignment.created_at : program.created_at ?? null;
        const sentAt = sentAtRaw ? new Date(sentAtRaw).getTime() : Number.NaN;
        const elapsedDays = Number.isFinite(sentAt) ? Math.floor((Date.now() - sentAt) / 86_400_000) : 0;
        const weekIndex = Math.min(weeks, Math.max(1, Math.floor(elapsedDays / 7) + 1));
        const days = await (0, db_1.q)(`select d.id, d.day_of_week, d.label, d.label_ar, d.workout_id,
              w.title as workout_title, w.name_ar as workout_title_ar, w.level, w.duration_minutes,
              (select count(*)::int from api.workout_exercises we where we.workout_id = d.workout_id) as exercise_count,
              a.id as assignment_id, a.status as assignment_status, a.scheduled_for
         from api.program_days d
         left join api.workouts w on w.id = d.workout_id
         left join api.workout_assignments a
                on a.client_id = $1 and a.workout_id = d.workout_id
               and a.scheduled_for >= date_trunc('week', current_date)::date
               and a.scheduled_for < date_trunc('week', current_date)::date + 7
        where d.program_id = $2 and d.week_index = $3
        order by d.day_of_week`, [user.id, program.id, weekIndex]);
        // Each day carries the exercises the coach put in that day's session, in
        // the order they are performed, so the plan screen can open a day and read
        // it without a second round trip per day.
        const workoutIds = [...new Set(days.map((d) => d.workout_id).filter((id) => Boolean(id)))];
        const exerciseRows = workoutIds.length
            ? await (0, db_1.q)(
            // The catalogue row is joined for its still: a session card shows the
            // first movement's picture, and it comes from the catalogue rather
            // than from a copy kept on the plan.
            `select we.id, we.workout_id, we.name, we.sets, we.reps, we.rest_seconds,
                  we.target_muscle, we.position_index, we.catalogue_id,
                  c.media_path as catalogue_media_path
             from api.workout_exercises we
             left join api.exercise_catalogue c on c.id = we.catalogue_id
            where we.workout_id = any($1::uuid[])
            order by we.position_index, we.created_at`, [workoutIds])
            : [];
        const byWorkout = new Map();
        for (const exercise of exerciseRows) {
            const list = byWorkout.get(exercise.workout_id) ?? [];
            list.push(exercise);
            byWorkout.set(exercise.workout_id, list);
        }
        return {
            program: {
                id: program.id,
                title: program.title,
                title_ar: program.title_ar ?? null,
                weeks,
                coach_name: program.coach_name ?? null,
            },
            week_index: weekIndex,
            own: false,
            days: days.map((day) => ({ ...day, exercises: day.workout_id ? byWorkout.get(day.workout_id) ?? [] : [] })),
            own_days: ownDays,
        };
    },
});
(0, http_1.route)({
    method: 'get',
    path: '/api/client/workouts',
    tag: 'Client',
    summary: 'My assigned workouts (optionally by date range)',
    auth: 'client',
    query: zod_1.z.object({
        from: zod_1.z.string().regex(/^\d{4}-\d{2}-\d{2}$/).optional(),
        to: zod_1.z.string().regex(/^\d{4}-\d{2}-\d{2}$/).optional(),
        status: zod_1.z.enum(['scheduled', 'in_progress', 'done', 'skipped']).optional(),
        limit: zod_1.z.coerce.number().int().min(1).max(100).default(30),
    }),
    handler: async ({ query, user }) => {
        const where = [`a.client_id = $1`];
        const params = [user.id];
        if (query.from) {
            params.push(query.from);
            where.push(`a.scheduled_for >= $${params.length}`);
        }
        if (query.to) {
            params.push(query.to);
            where.push(`a.scheduled_for <= $${params.length}`);
        }
        if (query.status) {
            params.push(query.status);
            where.push(`a.status = $${params.length}`);
        }
        const items = await (0, db_1.q)(`select a.id, a.scheduled_for, a.status, a.started_at, a.completed_at,
              w.id as workout_id, w.title, w.name_ar as title_ar, w.level, w.duration_minutes,
              (select count(*)::int from api.workout_exercises e where e.workout_id = w.id) as exercise_count
         from api.workout_assignments a join api.workouts w on w.id = a.workout_id
        where ${where.join(' and ')} and w.archived_at is null
        order by a.scheduled_for desc limit ${query.limit}`, params);
        return { items };
    },
});
(0, http_1.route)({
    method: 'get',
    path: '/api/client/workouts/:id',
    tag: 'Client',
    summary: 'One assigned workout with its exercises and my logged sets',
    auth: 'client',
    handler: async ({ params, user }) => {
        const assignment = await (0, db_1.one)(`select a.*, w.title, w.name_ar as title_ar, w.level, w.duration_minutes, w.description,
              u.full_name as coach_name
         from api.workout_assignments a
         join api.workouts w on w.id = a.workout_id
         left join api.users u on u.id = a.coach_id
        where a.id = $1 and a.client_id = $2 and w.archived_at is null`, [params.id, user.id]);
        if (!assignment)
            throw (0, util_1.notFound)('No such workout for you');
        // The session's rows carry the catalogue row behind each one, so the plan
        // can draw the movement's own still and its body part instead of a generic
        // icon. A row the coach typed himself has no catalogue_id and comes back
        // with nulls, which the screen handles.
        const exercises = await (0, db_1.q)(`select we.*, ec.media_path, ec.media_clip_path, ec.body_part, ec.equipment,
              ec.name_ar, ec.secondary_muscles, ec.secondary_muscles_ar,
              ec.instructions, ec.instructions_ar,
              bp.label_ar as body_part_ar, eq.label_ar as equipment_ar,
              tg.label_ar as target_muscle_ar
         from api.workout_exercises we
         left join api.exercise_catalogue ec on ec.id = we.catalogue_id
         left join api.exercise_taxonomy bp on bp.kind = 'body_part' and bp.key = ec.body_part
         left join api.exercise_taxonomy eq on eq.kind = 'equipment' and eq.key = ec.equipment
         left join api.exercise_taxonomy tg on tg.kind = 'target' and tg.key = ec.target_muscle
        where we.workout_id = $1
        order by we.position_index, we.created_at`, [assignment.workout_id]);
        const logs = await (0, db_1.q)(`select * from api.workout_logs where assignment_id = $1 order by completed_at`, [assignment.id]);
        // What the client has already ticked, so the plan opens with the ticks he
        // left rather than a blank list.
        const exerciseStatus = await (0, db_1.q)(`select workout_exercise_id, status from api.workout_exercise_status where assignment_id = $1`, [assignment.id]);
        // What he lifted for the same set of the same exercise last time. The set
        // rows on the card show it beside the range, so he is not guessing the
        // weight. Matched on the catalogue row when the coach picked one, and on the
        // name when he typed the exercise himself, and only from earlier sessions.
        const previous = await (0, db_1.q)(`select distinct on (we.id, l.set_number)
              we.id as workout_exercise_id, l.set_number, l.weight_kg, l.reps, l.completed_at
         from api.workout_exercises we
         join api.workout_exercises pe
           on coalesce(pe.catalogue_id, lower(pe.name)) = coalesce(we.catalogue_id, lower(we.name))
         join api.workout_logs l on l.exercise_id = pe.id and l.client_id = $2
        where we.workout_id = $1 and l.assignment_id <> $3
        order by we.id, l.set_number, l.completed_at desc`, [assignment.workout_id, user.id, assignment.id]);
        return { assignment, exercises, logs, exercise_status: exerciseStatus, previous };
    },
});
(0, http_1.route)({
    method: 'post',
    path: '/api/client/workouts/:id/start',
    tag: 'Client',
    summary: 'Mark a workout as started',
    auth: 'client',
    handler: async ({ params, user }) => {
        const row = await (0, db_1.one)(`update api.workout_assignments set status = 'in_progress', started_at = coalesce(started_at, now())
        where id = $1 and client_id = $2 and status in ('scheduled','in_progress') returning *`, [params.id, user.id]);
        if (!row)
            throw (0, util_1.notFound)('No open assignment with that id');
        return { assignment: row };
    },
});
(0, http_1.route)({
    method: 'post',
    path: '/api/client/workouts/:id/complete',
    tag: 'Client',
    summary: 'Mark a workout as done',
    auth: 'client',
    handler: async ({ params, user }) => {
        const row = await (0, db_1.one)(`update api.workout_assignments set status = 'done', completed_at = now(), started_at = coalesce(started_at, now())
        where id = $1 and client_id = $2 and status in ('scheduled','in_progress') returning *`, [params.id, user.id]);
        if (!row)
            throw (0, util_1.notFound)('No open assignment with that id');
        return { assignment: row };
    },
});
(0, http_1.route)({
    method: 'post',
    path: '/api/client/workouts/:id/logs',
    tag: 'Client',
    summary: 'Log one set (reps, weight, RPE)',
    auth: 'client',
    body: zod_1.z.object({
        exercise_id: uuid.optional(),
        set_number: zod_1.z.coerce.number().int().min(1).max(30),
        reps: zod_1.z.coerce.number().int().min(0).max(500).optional(),
        weight_kg: zod_1.z.coerce.number().min(0).max(500).optional(),
        rpe: zod_1.z.coerce.number().int().min(1).max(10).optional(),
    }),
    handler: async ({ params, body, user }) => {
        const assignment = await (0, db_1.one)(`select id from api.workout_assignments where id = $1 and client_id = $2`, [params.id, user.id]);
        if (!assignment)
            throw (0, util_1.notFound)('No such workout for you');
        const row = await (0, db_1.one)(`insert into api.workout_logs (assignment_id, exercise_id, client_id, set_number, reps, weight_kg, rpe)
       values ($1,$2,$3,$4,$5,$6,$7) returning *`, [assignment.id, body.exercise_id ?? null, user.id, body.set_number, body.reps ?? null, body.weight_kg ?? null, body.rpe ?? null]);
        return { log: row };
    },
});
(0, http_1.route)({
    method: 'get',
    path: '/api/client/progress',
    tag: 'Client',
    summary: 'My training numbers for the last 30 days',
    auth: 'client',
    handler: async ({ user }) => {
        const workouts = await (0, db_1.one)(`select count(*) filter (where status = 'done')::int as done,
              count(*) filter (where status = 'skipped')::int as skipped,
              count(*)::int as total
         from api.workout_assignments
        where client_id = $1 and scheduled_for >= current_date - interval '30 days'`, [user.id]);
        const sets = await (0, db_1.one)(`select count(*)::int as sets,
              coalesce(sum(reps),0)::int as reps,
              coalesce(sum(weight_kg * reps),0)::float as volume_kg
         from api.workout_logs where client_id = $1 and completed_at >= now() - interval '30 days'`, [user.id]);
        const meals = await (0, db_1.one)(`select count(*)::int as entries, coalesce(avg(energy_kcal),0)::float as avg_kcal
         from api.meal_entries where client_id = $1 and eaten_on >= current_date - interval '30 days'`, [user.id]);
        const weight = await (0, db_1.q)(`select weight_kg, created_at from api.goal_profiles where client_id = $1 order by created_at desc limit 10`, [user.id]);
        // The screen draws one row per session and a bar for each of the last seven
        // days, so the API answers with those two shapes instead of leaving the app
        // to guess them from a total.
        // The day goes out as a plain YYYY-MM-DD string, not a date object: the app
        // reads the first ten characters of it, and a date serialised to JSON picks
        // up the server's offset, which shifted every row a day back for anyone east
        // of UTC.
        const sessions = await (0, db_1.q)(`select coalesce(w.title, 'Workout') as title, w.name_ar as title_ar,
              to_char(date_trunc('day', l.completed_at), 'YYYY-MM-DD') as day,
              count(*)::int as sets,
              coalesce(sum(coalesce(l.weight_kg,0) * coalesce(l.reps,0)),0)::float as volume_kg
         from api.workout_logs l
         left join api.workout_assignments a on a.id = l.assignment_id
         left join api.workouts w on w.id = a.workout_id
        where l.client_id = $1 and l.completed_at >= now() - interval '120 days'
        group by 1, 2
        order by 2 desc, 1
        limit 20`, [user.id]);
        // Seven rows, Sunday first, for the week that contains today: the chart's
        // axis is fixed at Sunday through Saturday and the card above it says "this
        // week", so the values have to be that week and not a rolling seven days,
        // or every bar sits under the wrong day name. Built in SQL so the days and
        // the counts share one timezone. The old version keyed the database's day by
        // String(Date).slice(0, 10), which is "Tue Dec 15" and never matched a date,
        // so the chart was zeros for every client.
        const weekRows = await (0, db_1.q)(`with days as (
         select generate_series(
                  date_trunc('day', now()) - (extract(dow from now())::int) * interval '1 day',
                  date_trunc('day', now()) - (extract(dow from now())::int) * interval '1 day'
                    + interval '6 days',
                  interval '1 day') as day
       )
       select to_char(d.day, 'YYYY-MM-DD') as day,
              count(l.id)::int as sets
         from days d
         left join api.workout_logs l
                on l.client_id = $1
               and date_trunc('day', l.completed_at) = d.day
        group by 1
        order by 1`, [user.id]);
        const week_sets = weekRows.map((row) => Number(row.sets ?? 0));
        return { workouts, sets, meals, weight_history: weight, sessions, week_sets };
    },
});
/* ------------------------------ meals ------------------------------ */
(0, http_1.route)({
    method: 'get',
    path: '/api/client/meals',
    tag: 'Client',
    summary: 'My food log for a day, with totals',
    auth: 'client',
    query: zod_1.z.object({ date: zod_1.z.string().regex(/^\d{4}-\d{2}-\d{2}$/).default((0, util_1.today)()) }),
    handler: async ({ query, user }) => {
        const items = await (0, db_1.q)(`select * from api.meal_entries where client_id = $1 and eaten_on = $2 order by created_at`, [user.id, query.date]);
        const totals = items.reduce((acc, m) => ({
            kcal: acc.kcal + Number(m.energy_kcal ?? 0),
            protein_g: acc.protein_g + Number(m.protein_g ?? 0),
            carb_g: acc.carb_g + Number(m.carb_g ?? 0),
            fat_g: acc.fat_g + Number(m.fat_g ?? 0),
        }), { kcal: 0, protein_g: 0, carb_g: 0, fat_g: 0 });
        return { date: query.date, items, totals };
    },
});
(0, http_1.route)({
    method: 'post',
    path: '/api/client/meals',
    tag: 'Client',
    summary: 'Log a meal (from the coach library or by hand, with an optional photo)',
    auth: 'client',
    body: zod_1.z.object({
        name: zod_1.z.string().trim().min(1).max(120),
        meal_slot: zod_1.z.enum(['breakfast', 'lunch', 'dinner', 'snack']).default('lunch'),
        eaten_on: zod_1.z.string().regex(/^\d{4}-\d{2}-\d{2}$/).optional(),
        meal_id: uuid.optional(),
        grams: zod_1.z.coerce.number().min(0).max(5000).optional(),
        energy_kcal: zod_1.z.coerce.number().min(0).max(10000).optional(),
        protein_g: zod_1.z.coerce.number().min(0).max(1000).optional(),
        carb_g: zod_1.z.coerce.number().min(0).max(1000).optional(),
        fat_g: zod_1.z.coerce.number().min(0).max(1000).optional(),
        photo_url: zod_1.z.string().trim().max(500).optional(),
        note: zod_1.z.string().trim().max(500).optional(),
        amount: zod_1.z.coerce.number().min(0).max(100000).optional(),
        unit: zod_1.z.string().trim().max(20).optional(),
        is_estimate: zod_1.z.boolean().optional(),
        brand: zod_1.z.string().trim().max(80).optional(),
        fibre_g: zod_1.z.coerce.number().min(0).max(200).optional(),
        food_id: uuid.optional(),
    }),
    handler: async ({ body, user }) => {
        let kcal = body.energy_kcal ?? null;
        let protein = body.protein_g ?? null;
        let carb = body.carb_g ?? null;
        let fat = body.fat_g ?? null;
        if (body.meal_id) {
            const meal = await (0, db_1.one)(`select * from api.meals where id = $1`, [body.meal_id]);
            if (!meal)
                throw (0, util_1.notFound)('No such meal in the library');
            const factor = body.grams && meal.kcal ? Number(body.grams) / 100 : 1;
            kcal = kcal ?? Math.round(Number(meal.kcal ?? 0) * factor);
            protein = protein ?? Number(meal.protein_g ?? 0) * factor;
            carb = carb ?? Number(meal.carbs_g ?? 0) * factor;
            fat = fat ?? Number(meal.fat_g ?? 0) * factor;
        }
        const row = await (0, db_1.one)(`insert into api.meal_entries (client_id, coach_id, eaten_on, meal_slot, name, meal_id, grams, energy_kcal, protein_g, carb_g, fat_g, photo_url, note,
                                     amount, unit, is_estimate, brand, fibre_g, food_id)
       values ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13,$14,$15,$16,$17,$18,$19) returning *`, [
            user.id,
            await (0, domain_1.myCoachId)(user.id),
            body.eaten_on ?? (0, util_1.today)(),
            body.meal_slot,
            body.name,
            body.meal_id ?? null,
            body.grams ?? null,
            kcal,
            protein,
            carb,
            fat,
            body.photo_url ?? null,
            body.note ?? null,
            body.amount ?? null,
            body.unit ?? null,
            body.is_estimate ?? false,
            body.brand ?? null,
            body.fibre_g ?? null,
            body.food_id ?? null,
        ]);
        return { entry: row };
    },
});
(0, http_1.route)({
    method: 'patch',
    path: '/api/client/meals/:id',
    tag: 'Client',
    summary: 'Change a meal I logged, or drop its photo',
    description: 'A photo attached to a logged meal can be wrong. Sending null removes it; the entry itself stays.',
    auth: 'client',
    body: zod_1.z.object({
        photo_url: zod_1.z.string().trim().max(500).nullable().optional(),
        name: zod_1.z.string().trim().min(1).max(120).optional(),
        note: zod_1.z.string().trim().max(500).nullable().optional(),
    }),
    handler: async ({ params, body, user }) => {
        const sets = [];
        const args = [];
        for (const [column, value] of [
            ['photo_url', body.photo_url],
            ['name', body.name],
            ['note', body.note],
        ]) {
            if (value !== undefined) {
                args.push(value);
                sets.push(`${column} = $${args.length}`);
            }
        }
        if (!sets.length)
            throw (0, util_1.badRequest)('Nothing to change');
        args.push(params.id, user.id);
        const rows = await (0, db_1.q)(`update api.meal_entries set ${sets.join(', ')}
        where id = $${args.length - 1} and client_id = $${args.length} returning *`, args);
        if (!rows.length)
            throw (0, util_1.notFound)('No such meal entry');
        return { meal: rows[0] };
    },
});
(0, http_1.route)({
    method: 'delete',
    path: '/api/client/chat/:messageId',
    tag: 'Client',
    summary: 'Delete a message, for me or for both sides',
    description: 'for_me hides it from my thread only. everyone takes it back from both: the words and the file go, and the coach sees that a message was deleted.',
    auth: 'client',
    query: zod_1.z.object({ scope: zod_1.z.enum(['me', 'everyone']).default('me') }),
    handler: async ({ params, query, user }) => {
        const coachId = await (0, domain_1.myCoachId)(user.id);
        if (!coachId)
            throw (0, util_1.forbidden)('You have no active coach yet.', 'no_coach');
        const row = await (0, db_1.one)(`select * from api.chat_messages where id = $1 and client_id = $2 and coach_id = $3`, [params.messageId, user.id, coachId]);
        if (!row)
            throw (0, util_1.notFound)('No such message in this thread');
        if (query.scope === 'me') {
            await (0, db_1.q)(`insert into api.chat_message_hides (message_id, user_id) values ($1, $2)
         on conflict do nothing`, [row.id, user.id]);
            return { status: 'hidden', id: row.id };
        }
        if (row.sender_id !== user.id) {
            throw (0, util_1.forbidden)('Only the sender can delete a message for both sides.', 'not_sender');
        }
        const updated = await (0, db_1.one)(`update api.chat_messages
          set body = '', attachment_url = null, attachment_type = null,
              attachment_duration_s = null, deleted_at = now(), deleted_by = $2
        where id = $1 returning *`, [row.id, user.id]);
        await dropUploadFor(row.attachment_url);
        return { status: 'deleted', message: updated };
    },
});
(0, http_1.route)({
    method: 'delete',
    path: '/api/client/meals/:id',
    tag: 'Client',
    summary: 'Remove a meal from my log',
    auth: 'client',
    handler: async ({ params, user }) => {
        const rows = await (0, db_1.q)(`delete from api.meal_entries where id = $1 and client_id = $2 returning id`, [params.id, user.id]);
        if (!rows.length)
            throw (0, util_1.notFound)('No such meal entry');
        return { status: 'deleted', id: rows[0].id };
    },
});
/* ------------------------------ sessions ------------------------------ */
(0, http_1.route)({
    method: 'get',
    path: '/api/client/sessions',
    tag: 'Client',
    summary: 'My booked sessions with the coach',
    auth: 'client',
    query: zod_1.z.object({ when: zod_1.z.enum(['upcoming', 'past', 'all']).default('upcoming') }),
    handler: async ({ query, user }) => {
        const filter = query.when === 'upcoming' ? `and s.starts_at >= now()` : query.when === 'past' ? `and s.starts_at < now()` : '';
        const items = await (0, db_1.q)(`select s.*, u.full_name as coach_name from api.sessions s join api.users u on u.id = s.coach_id
        where s.client_id = $1 ${filter} order by s.starts_at desc limit 50`, [user.id]);
        return { items };
    },
});
(0, http_1.route)({
    method: 'post',
    path: '/api/client/sessions/:id/cancel',
    tag: 'Client',
    summary: 'Cancel a session',
    auth: 'client',
    handler: async ({ params, user }) => {
        const row = await (0, db_1.one)(`update api.sessions set status = 'canceled', updated_at = now()
        where id = $1 and client_id = $2 and status = 'scheduled' returning *`, [params.id, user.id]);
        if (!row)
            throw (0, util_1.notFound)('No cancellable session with that id');
        return { session: row };
    },
});
/* ------------------------------ chat ------------------------------ */
(0, http_1.route)({
    method: 'get',
    path: '/api/client/chat',
    tag: 'Client',
    summary: 'Messages with my coach',
    auth: 'client',
    query: zod_1.z.object({ before: zod_1.z.string().datetime().optional(), limit: zod_1.z.coerce.number().int().min(1).max(100).default(50) }),
    handler: async ({ query, user }) => {
        const coachId = await (0, domain_1.myCoachId)(user.id);
        if (!coachId)
            throw (0, util_1.forbidden)('You have no active coach yet.', 'no_coach');
        const params = [user.id, coachId];
        let clause = '';
        if (query.before) {
            params.push(query.before);
            clause = `and created_at < $${params.length}`;
        }
        const items = await (0, db_1.q)(`select * from api.chat_messages m
        where client_id = $1 and coach_id = $2 ${clause}
          and not exists (
            select 1 from api.chat_message_hides h
             where h.message_id = m.id and h.user_id = $1)
        order by created_at desc limit ${query.limit}`, params);
        await (0, db_1.q)(`update api.chat_messages set read_at = now() where client_id = $1 and coach_id = $2 and sender_id <> $1 and read_at is null`, [
            user.id,
            coachId,
        ]);
        return { items: items.reverse() };
    },
});
(0, http_1.route)({
    method: 'post',
    path: '/api/client/chat',
    tag: 'Client',
    summary: 'Send a message to my coach',
    auth: 'client',
    body: zod_1.z
        .object({
        body: zod_1.z.string().trim().max(2000),
        attachment_url: zod_1.z.string().trim().max(500).optional(),
        attachment_type: zod_1.z.enum(['image', 'video', 'audio']).optional(),
        // A recorded note is timed by the phone that recorded it: the row keeps
        // that length so the bubble can show it before the player has read the
        // file, the same way the coach's own notes carry theirs.
        attachment_duration_s: zod_1.z.coerce.number().int().min(0).max(3600).optional(),
        // The same token twice is the same message: a retry after a timeout the
        // server never saw as a failure answers with the row already written
        // instead of posting it again.
        client_token: zod_1.z.string().trim().min(8).max(80).optional(),
    })
        // A file is a message on its own: a voice note has no words to type.
        .refine((value) => value.body.length > 0 || (value.attachment_url?.length ?? 0) > 0, {
        message: 'Send words or a file.',
    }),
    handler: async ({ body, user }) => {
        const coachId = await (0, domain_1.myCoachId)(user.id);
        if (!coachId)
            throw (0, util_1.forbidden)('You have no active coach yet.', 'no_coach');
        const token = body.client_token ?? null;
        try {
            const row = await (0, db_1.one)(`insert into api.chat_messages (client_id, coach_id, sender_id, body, attachment_url, attachment_type, attachment_duration_s, client_token)
         values ($1,$2,$3,$4,$5,$6,$7,$8) returning *`, [
                user.id,
                coachId,
                user.id,
                body.body,
                body.attachment_url ?? null,
                body.attachment_type ?? null,
                body.attachment_duration_s ?? null,
                token,
            ]);
            // The row is the record; the notification is what tells him it arrived.
            await (0, notify_1.notify)({
                userId: coachId,
                kind: 'chat.message',
                title: 'رسالة جديدة من عميل',
                // A note has no words to quote, so the notification names it instead of
                // arriving empty.
                body: body.body.slice(0, 140) ||
                    (body.attachment_type === 'audio' ? 'رسالة صوتية' : 'مرفق'),
                data: { client_id: user.id, message_id: row.id },
            });
            return { message: row, duplicate: false };
        }
        catch (err) {
            // 23505 on the (sender, token) index: this exact send already landed.
            if (err?.code !== '23505' || !token)
                throw err;
            const existing = await (0, db_1.one)(`select * from api.chat_messages where sender_id = $1 and client_token = $2`, [user.id, token]);
            // The insert was refused, so a row with this token must exist. If it does
            // not, say so instead of answering with a message that was never written.
            if (!existing)
                throw (0, util_1.conflict)('The message could not be saved. Try sending it again.', 'chat_send_failed');
            return { message: existing, duplicate: true };
        }
    },
});
/* ------------------------------ form checks ------------------------------ */
(0, http_1.route)({
    method: 'get',
    path: '/api/client/form-checks',
    tag: 'Client',
    summary: 'My form-check clips and the coach replies',
    auth: 'client',
    handler: async ({ user }) => {
        const items = await (0, db_1.q)(`select * from api.form_checks where client_id = $1 order by created_at desc limit 50`, [user.id]);
        return { items };
    },
});
(0, http_1.route)({
    method: 'post',
    path: '/api/client/form-checks',
    tag: 'Client',
    summary: 'Send a form-check clip to my coach',
    auth: 'client',
    body: zod_1.z.object({
        video_url: zod_1.z.string().trim().min(3).max(500),
        exercise: zod_1.z.string().trim().max(120).optional(),
        note: zod_1.z.string().trim().max(500).optional(),
        duration_seconds: zod_1.z.coerce.number().int().min(0).max(3600).optional(),
    }),
    handler: async ({ body, user }) => {
        const coachId = await (0, domain_1.myCoachId)(user.id);
        if (!coachId)
            throw (0, util_1.badRequest)('You have no active coach yet, so there is nobody to review the clip.');
        const row = await (0, db_1.one)(`insert into api.form_checks (client_id, coach_id, exercise, video_url, note, duration_seconds)
       values ($1,$2,$3,$4,$5,$6) returning *`, [user.id, coachId, body.exercise ?? null, body.video_url, body.note ?? null, body.duration_seconds ?? null]);
        return { form_check: row };
    },
});
(0, http_1.route)({
    method: 'get',
    path: '/api/client/coach',
    tag: 'Client',
    summary: 'My current coach, if I have one',
    auth: 'client',
    handler: async ({ user }) => {
        const coachId = await (0, domain_1.myCoachId)(user.id);
        if (!coachId)
            return { coach: null };
        const coach = await (0, db_1.one)(`select c.user_id as id, u.full_name, u.avatar_url, c.headline, c.bio, c.specialty, c.city, c.rating, c.cover_url
         from api.coaches c join api.users u on u.id = c.user_id where c.user_id = $1`, [coachId]);
        return { coach };
    },
});
(0, http_1.route)({
    method: 'post',
    path: '/api/client/workouts/:id/exercises/:exerciseId/status',
    tag: 'Client',
    summary: 'Tick one exercise inside a workout (pending / done / skipped)',
    auth: 'client',
    body: zod_1.z.object({ status: zod_1.z.enum(['pending', 'done', 'skipped']) }),
    handler: async ({ params, body, user }) => {
        const assignment = await (0, db_1.one)(`select id from api.workout_assignments where id = $1 and client_id = $2`, [params.id, user.id]);
        if (!assignment)
            throw (0, util_1.notFound)('No such workout for you');
        const exercise = await (0, db_1.one)(`select e.id from api.workout_exercises e join api.workout_assignments a on a.workout_id = e.workout_id
        where e.id = $1 and a.id = $2`, [params.exerciseId, assignment.id]);
        if (!exercise)
            throw (0, util_1.notFound)('That exercise is not part of this workout');
        const row = await (0, db_1.one)(`insert into api.workout_exercise_status (assignment_id, workout_exercise_id, client_id, status)
       values ($1,$2,$3,$4)
       on conflict (assignment_id, workout_exercise_id)
         do update set status = excluded.status, updated_at = now()
       returning *`, [assignment.id, params.exerciseId, user.id, body.status]);
        return { exercise_status: row };
    },
});
(0, http_1.route)({
    method: 'post',
    path: '/api/client/workouts',
    tag: 'Client',
    summary: 'Build my own workout from the catalogue and start it today',
    description: 'For the client workout builder: creates a personal workout plus an assignment for today, so it behaves like any other workout on his screens.',
    auth: 'client',
    body: zod_1.z.object({
        title: zod_1.z.string().trim().min(2).max(120),
        level: zod_1.z.enum(['beginner', 'intermediate', 'advanced']).default('intermediate'),
        scheduled_for: zod_1.z.string().regex(/^\d{4}-\d{2}-\d{2}$/).optional(),
        exercises: zod_1.z
            .array(zod_1.z.object({
            catalogue_id: zod_1.z.string().trim().max(40).optional(),
            name: zod_1.z.string().trim().min(2).max(120),
            sets: zod_1.z.coerce.number().int().min(1).max(20).default(3),
            reps: zod_1.z.string().trim().max(20).default('10'),
            rest_seconds: zod_1.z.coerce.number().int().min(0).max(600).default(60),
            target_muscle: zod_1.z.string().trim().max(60).optional(),
            // The load he puts on the bar. The coach's builder has had it all
            // along; the client's own builder needs it too, or the set rows have
            // nothing to start from.
            target_weight_kg: zod_1.z.coerce.number().min(0).max(1000).nullable().optional(),
        }))
            .min(1)
            .max(40),
    }),
    handler: async ({ body, user }) => {
        // His own workout: created_by is him and coach_id stays null, whether or not
        // he has a coach. A plan he built himself is not the coach's, so it never
        // lands in the coach's lists and only he can change it.
        const workout = await (0, db_1.one)(`insert into api.workouts (coach_id, created_by, title, level, is_template)
       values (null,$1,$2,$3,false) returning *`, [user.id, body.title, body.level]);
        for (let i = 0; i < body.exercises.length; i++) {
            const e = body.exercises[i];
            await (0, db_1.q)(`insert into api.workout_exercises (workout_id, catalogue_id, name, sets, reps, rest_seconds, target_muscle, position_index, target_weight_kg)
         values ($1,$2,$3,$4,$5,$6,$7,$8,$9)`, [workout.id, e.catalogue_id ?? null, e.name, e.sets, e.reps, e.rest_seconds, e.target_muscle ?? null, i, e.target_weight_kg ?? null]);
        }
        const assignment = await (0, db_1.one)(`insert into api.workout_assignments (workout_id, client_id, coach_id, scheduled_for)
       values ($1,$2,$3,$4) returning *`, [workout.id, user.id, null, body.scheduled_for ?? (0, util_1.today)()]);
        const exercises = await (0, db_1.q)(`select * from api.workout_exercises where workout_id = $1 order by position_index`, [workout.id]);
        return { workout, exercises, assignment };
    },
});
/* ------------------------- his own workouts: edit ------------------------- */
/** The workout, but only if he made it. A coach's plan is not his to rewrite. */
async function myOwnWorkout(workoutId, userId) {
    const workout = await (0, db_1.one)(`select * from api.workouts where id = $1 and created_by = $2 and archived_at is null`, [workoutId, userId]);
    if (!workout)
        throw (0, util_1.notFound)('No workout of yours with that id');
    return workout;
}
(0, http_1.route)({
    method: 'patch',
    path: '/api/client/workouts/:id',
    tag: 'Client',
    summary: 'Rename my own workout or change its level',
    auth: 'client',
    params: zod_1.z.object({ id: uuid }),
    body: zod_1.z.object({
        title: zod_1.z.string().trim().min(2).max(120).optional(),
        level: zod_1.z.enum(['beginner', 'intermediate', 'advanced']).optional(),
    }),
    handler: async ({ params, body, user }) => {
        const workout = await myOwnWorkout(params.id, user.id);
        const row = await (0, db_1.one)(`update api.workouts
          set title = coalesce($2, title), level = coalesce($3, level), updated_at = now()
        where id = $1 returning *`, [workout.id, body.title ?? null, body.level ?? null]);
        return { workout: row };
    },
});
(0, http_1.route)({
    method: 'patch',
    path: '/api/client/workouts/:id/exercises/:exerciseId',
    tag: 'Client',
    summary: 'Change one exercise on my own workout',
    auth: 'client',
    params: zod_1.z.object({ id: uuid, exerciseId: uuid }),
    body: zod_1.z.object({
        sets: zod_1.z.coerce.number().int().min(1).max(20).optional(),
        reps: zod_1.z.string().trim().min(1).max(20).optional(),
        rest_seconds: zod_1.z.coerce.number().int().min(0).max(600).optional(),
        target_weight_kg: zod_1.z.coerce.number().min(0).max(1000).nullable().optional(),
    }),
    handler: async ({ params, body, user }) => {
        const workout = await myOwnWorkout(params.id, user.id);
        const exercise = await (0, db_1.one)(`select * from api.workout_exercises where id = $1 and workout_id = $2`, [params.exerciseId, workout.id]);
        if (!exercise)
            throw (0, util_1.notFound)('That exercise is not on this workout');
        const row = await (0, db_1.one)(`update api.workout_exercises
          set sets = coalesce($2, sets),
              reps = coalesce($3, reps),
              rest_seconds = coalesce($4, rest_seconds),
              target_weight_kg = case when $6 then $5 else target_weight_kg end
        where id = $1 returning *`, [
            exercise.id,
            body.sets ?? null,
            body.reps ?? null,
            body.rest_seconds ?? null,
            body.target_weight_kg ?? null,
            body.target_weight_kg !== undefined,
        ]);
        return { exercise: row };
    },
});
(0, http_1.route)({
    method: 'post',
    path: '/api/client/workouts/:id/exercises',
    tag: 'Client',
    summary: 'Add one exercise to my own workout',
    auth: 'client',
    params: zod_1.z.object({ id: uuid }),
    body: zod_1.z.object({
        catalogue_id: zod_1.z.string().trim().max(40).optional(),
        name: zod_1.z.string().trim().min(2).max(120),
        sets: zod_1.z.coerce.number().int().min(1).max(20).default(3),
        reps: zod_1.z.string().trim().max(20).default('10'),
        rest_seconds: zod_1.z.coerce.number().int().min(0).max(600).default(60),
        target_muscle: zod_1.z.string().trim().max(60).optional(),
        target_weight_kg: zod_1.z.coerce.number().min(0).max(1000).nullable().optional(),
    }),
    handler: async ({ params, body, user }) => {
        const workout = await myOwnWorkout(params.id, user.id);
        const position = await (0, db_1.one)(`select coalesce(max(position_index) + 1, 0)::int as next from api.workout_exercises where workout_id = $1`, [workout.id]);
        const row = await (0, db_1.one)(`insert into api.workout_exercises
         (workout_id, catalogue_id, name, sets, reps, rest_seconds, target_muscle, position_index, target_weight_kg)
       values ($1,$2,$3,$4,$5,$6,$7,$8,$9) returning *`, [
            workout.id,
            body.catalogue_id ?? null,
            body.name,
            body.sets,
            body.reps,
            body.rest_seconds,
            body.target_muscle ?? null,
            position?.next ?? 0,
            body.target_weight_kg ?? null,
        ]);
        return { exercise: row };
    },
});
(0, http_1.route)({
    method: 'delete',
    path: '/api/client/workouts/:id/exercises/:exerciseId',
    tag: 'Client',
    summary: 'Take one exercise off my own workout',
    auth: 'client',
    params: zod_1.z.object({ id: uuid, exerciseId: uuid }),
    handler: async ({ params, user }) => {
        const workout = await myOwnWorkout(params.id, user.id);
        const exercise = await (0, db_1.one)(`select id from api.workout_exercises where id = $1 and workout_id = $2`, [params.exerciseId, workout.id]);
        if (!exercise)
            throw (0, util_1.notFound)('That exercise is not on this workout');
        // A row he has already logged sets against stays: those logs are his
        // history, and dropping the row would leave them pointing at nothing.
        const logged = await (0, db_1.one)(`select count(*)::text as n from api.workout_logs where exercise_id = $1`, [exercise.id]);
        if (Number(logged?.n ?? 0) > 0) {
            throw (0, util_1.conflict)('You have already logged sets on that exercise, so it stays in your history.');
        }
        await (0, db_1.q)(`delete from api.workout_exercises where id = $1`, [exercise.id]);
        return { deleted: true };
    },
});
(0, http_1.route)({
    method: 'delete',
    path: '/api/client/workouts/:id',
    tag: 'Client',
    summary: 'Delete my own workout',
    description: 'Archives it rather than dropping it: the assignments and the sets he logged behind it stay in his history, and it stops appearing in his plans.',
    auth: 'client',
    params: zod_1.z.object({ id: uuid }),
    handler: async ({ params, user }) => {
        const workout = await myOwnWorkout(params.id, user.id);
        await (0, db_1.q)(`update api.workouts set archived_at = now() where id = $1`, [workout.id]);
        return { archived: true };
    },
});
/* ------------------------------ water ------------------------------ */
/// The client's own day. Cairo, not UTC: the count has to turn over at his
/// midnight, and a cup drunk at 1am belongs to that day.
const CAIRO_DAY = `(now() at time zone 'Africa/Cairo')::date`;
/// Eight cups, the goal the card draws.
const WATER_GOAL = 8;
(0, http_1.route)({
    method: 'get',
    path: '/api/client/water',
    tag: 'Client',
    summary: 'Cups of water I have drunk today',
    description: "Today on the Africa/Cairo calendar, with the goal the card draws.",
    auth: 'client',
    handler: async ({ user }) => {
        const row = await (0, db_1.one)(`select to_char(${CAIRO_DAY}, 'YYYY-MM-DD') as day,
              coalesce((select cups from api.water_log where client_id = $1 and day = ${CAIRO_DAY}), 0)::int as cups`, [user.id]);
        return { day: row.day, cups: row.cups, goal: WATER_GOAL };
    },
});
(0, http_1.route)({
    method: 'put',
    path: '/api/client/water',
    tag: 'Client',
    summary: 'Set how many cups I have drunk today',
    description: 'Upserts today\'s row, so a tap is one write and a day can never have two rows.',
    auth: 'client',
    body: zod_1.z.object({ cups: zod_1.z.coerce.number().int().min(0).max(40) }),
    handler: async ({ body, user }) => {
        const row = await (0, db_1.one)(`insert into api.water_log (client_id, day, cups) values ($1, ${CAIRO_DAY}, $2)
       on conflict (client_id, day) do update set cups = excluded.cups, updated_at = now()
       returning to_char(day, 'YYYY-MM-DD') as day, cups`, [user.id, body.cups]);
        return { day: row.day, cups: Number(row.cups), goal: WATER_GOAL };
    },
});
