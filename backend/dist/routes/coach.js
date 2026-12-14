"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
const zod_1 = require("zod");
const db_1 = require("../db");
const util_1 = require("../util");
const http_1 = require("../http");
const domain_1 = require("../domain");
const uuid = zod_1.z.string().uuid();
/* ------------------------------ profile + application (pending coaches allowed) ------------------------------ */
(0, http_1.route)({
    method: 'get',
    path: '/api/coach/me',
    tag: 'Coach',
    summary: 'My coach profile and approval state',
    description: 'The only coach endpoints a not-yet-approved coach can call, together with the application ones.',
    auth: 'coach',
    handler: async ({ user }) => {
        const coach = await (0, db_1.one)(`select * from api.coaches where user_id = $1`, [user.id]);
        const application = await (0, db_1.one)(`select * from api.coach_applications where coach_id = $1 order by created_at desc limit 1`, [user.id]);
        const plans = await (0, db_1.q)(`select id, name, price_cents, currency, interval_months, is_active from api.plans where coach_id = $1`, [
            user.id,
        ]);
        const profile = await (0, db_1.one)(`select phone, avatar_url from api.users where id = $1`, [user.id]);
        return {
            user: {
                id: user.id,
                email: user.email,
                full_name: user.full_name,
                phone: profile?.phone ?? null,
                avatar_url: profile?.avatar_url ?? null,
            },
            coach,
            application: application ? { ...application, submitted_at: application.created_at } : null,
            approved: coach?.approval_status === 'approved',
            plans,
            message: coach?.approval_status === 'approved'
                ? 'Approved. All coach endpoints are open.'
                : 'Waiting for an admin to approve the account. Only /api/coach/me and the application endpoints work until then.',
        };
    },
});
(0, http_1.route)({
    method: 'patch',
    path: '/api/coach/me',
    tag: 'Coach',
    summary: 'Update my public coach profile',
    auth: 'coach',
    body: zod_1.z.object({
        headline: zod_1.z.string().trim().max(120).optional(),
        bio: zod_1.z.string().trim().max(2000).optional(),
        specialty: zod_1.z.string().trim().max(80).optional(),
        city: zod_1.z.string().trim().max(80).optional(),
        years_experience: zod_1.z.coerce.number().int().min(0).max(70).optional(),
        cover_url: zod_1.z.string().trim().max(500).optional(),
        is_listed: zod_1.z.boolean().optional(),
    }),
    handler: async ({ body, user }) => {
        const coach = await (0, db_1.one)(`update api.coaches set
         headline = coalesce($2, headline), bio = coalesce($3, bio), specialty = coalesce($4, specialty),
         city = coalesce($5, city), years_experience = coalesce($6, years_experience),
         cover_url = coalesce($7, cover_url), is_listed = coalesce($8, is_listed), updated_at = now()
       where user_id = $1 returning *`, [
            user.id,
            body.headline ?? null,
            body.bio ?? null,
            body.specialty ?? null,
            body.city ?? null,
            body.years_experience ?? null,
            body.cover_url ?? null,
            body.is_listed ?? null,
        ]);
        return { coach };
    },
});
(0, http_1.route)({
    method: 'post',
    path: '/api/coach/application',
    tag: 'Coach',
    summary: 'Send the coach application (the three steps in the coach app)',
    description: 'Takes exactly what the coach app collects: personal details from step 1, specialities chips plus years and certifications from step 2, bio and the uploaded certificate from step 3. Upload the certificate first with POST /api/uploads and send its url as `verification_url`.',
    auth: 'coach',
    body: zod_1.z.object({
        full_name: zod_1.z.string().trim().min(1).max(120),
        email: zod_1.z.string().trim().email().max(200),
        phone: zod_1.z.string().trim().min(5).max(32),
        date_of_birth: zod_1.z.string().regex(/^\d{4}-\d{2}-\d{2}$/, 'Use yyyy-mm-dd'),
        country: zod_1.z.string().trim().min(2).max(80),
        specialities: zod_1.z.array(zod_1.z.string().trim().min(2).max(60)).min(1).max(12),
        years_experience: zod_1.z.coerce.number().int().min(0).max(70),
        certifications: zod_1.z.string().trim().max(1000).optional(),
        bio: zod_1.z.string().trim().min(1).max(2000),
        verification_url: zod_1.z.string().trim().min(3).max(500),
    }),
    responses: { '409': 'An application is already waiting for review' },
    handler: async ({ body, user, req }) => (0, util_1.idempotent)({
        key: (0, util_1.requestKey)(req.headers),
        route: 'POST /api/coach/application',
        userId: user.id,
        run: async () => {
            const open = await (0, db_1.one)(`select id, status from api.coach_applications where coach_id = $1 and status = 'pending' limit 1`, [user.id]);
            if (open)
                throw (0, util_1.conflict)('You already have an application waiting for review.', 'application_pending');
            const row = await (0, db_1.one)(`insert into api.coach_applications
             (coach_id, full_name, email, phone, date_of_birth, country, specialities, years_experience, certifications, bio, verification_url)
           values ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11) returning *`, [
                user.id,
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
            ]);
            await (0, db_1.q)(`update api.coaches set
             specialty = coalesce(specialty, $2),
             specialities = $3,
             years_experience = coalesce(years_experience, $4),
             certifications = coalesce($5, certifications),
             bio = coalesce(bio, $6),
             date_of_birth = coalesce(date_of_birth, $7),
             country = coalesce(country, $8),
             updated_at = now()
           where user_id = $1`, [
                user.id,
                body.specialities[0] ?? null,
                body.specialities,
                body.years_experience,
                body.certifications ?? null,
                body.bio,
                body.date_of_birth,
                body.country,
            ]);
            await (0, db_1.q)(`update api.users set phone = coalesce(phone, $2), full_name = coalesce(full_name, $3) where id = $1`, [
                user.id,
                body.phone,
                body.full_name,
            ]);
            return { application: row, message: 'Application sent. An admin reviews it and the answer arrives by email.' };
        },
    }),
});
(0, http_1.route)({
    method: 'get',
    path: '/api/coach/application',
    tag: 'Coach',
    summary: 'My coach applications and their status',
    auth: 'coach',
    handler: async ({ user }) => {
        const items = await (0, db_1.q)(`select * from api.coach_applications where coach_id = $1 order by created_at desc`, [user.id]);
        return { items, latest: items[0] ?? null };
    },
});
/* ------------------------------ clients ------------------------------ */
(0, http_1.route)({
    method: 'get',
    path: '/api/coach/clients',
    tag: 'Coach',
    summary: 'My client roster',
    auth: 'coach-approved',
    query: zod_1.z.object({ q: zod_1.z.string().trim().max(80).optional() }),
    handler: async ({ query, user }) => {
        const params = [user.id];
        let clause = '';
        if (query.q) {
            params.push(`%${query.q}%`);
            clause = `and (u.full_name ilike $${params.length} or u.email ilike $${params.length})`;
        }
        const items = await (0, db_1.q)(`select u.id, u.email, u.full_name, u.phone, u.avatar_url,
              s.id as subscription_id, s.status as subscription_status, s.current_period_end,
              (select count(*)::int from api.workout_assignments a where a.client_id = u.id and a.coach_id = $1 and a.status = 'done') as workouts_done,
              (select max(created_at) from api.chat_messages m where m.client_id = u.id and m.coach_id = $1) as last_message_at
         from api.subscriptions s join api.users u on u.id = s.client_id
        where s.coach_id = $1 and s.status in ('active','past_due') ${clause}
        order by u.full_name`, params);
        return { items };
    },
});
(0, http_1.route)({
    method: 'get',
    path: '/api/coach/clients/:id',
    tag: 'Coach',
    summary: 'One client: profile, targets, programme, recent workouts',
    auth: 'coach-approved',
    handler: async ({ params, user }) => {
        const client = await (0, domain_1.clientOfCoach)(user.id, params.id);
        const goal = await (0, db_1.one)(`select * from api.goal_profiles where client_id = $1 order by created_at desc limit 1`, [params.id]);
        const targets = await (0, db_1.q)(`select * from api.nutrition_targets where client_id = $1 order by effective_from desc limit 5`, [params.id]);
        const program = await (0, db_1.one)(`select * from api.training_programs where client_id = $1 and coach_id = $2 and is_active order by created_at desc limit 1`, [params.id, user.id]);
        const assignments = await (0, db_1.q)(`select a.id, a.scheduled_for, a.status, w.title from api.workout_assignments a join api.workouts w on w.id = a.workout_id
        where a.client_id = $1 and a.coach_id = $2 order by a.scheduled_for desc limit 10`, [params.id, user.id]);
        const meals = await (0, db_1.q)(`select * from api.meal_entries where client_id = $1 order by created_at desc limit 10`, [params.id]);
        return { client, goal_profile: goal, nutrition_targets: targets, program, recent_assignments: assignments, recent_meals: meals };
    },
});
(0, http_1.route)({
    method: 'get',
    path: '/api/coach/clients/:id/progress',
    tag: 'Coach',
    summary: 'A client\'s training numbers',
    auth: 'coach-approved',
    handler: async ({ params, user }) => {
        await (0, domain_1.assertCoachOwnsClient)(user.id, params.id);
        const workouts = await (0, db_1.one)(`select count(*) filter (where status = 'done')::int as done, count(*)::int as total
         from api.workout_assignments where client_id = $1 and coach_id = $2 and scheduled_for >= current_date - interval '30 days'`, [params.id, user.id]);
        const sets = await (0, db_1.one)(`select count(*)::int as sets, coalesce(sum(weight_kg * reps),0)::float as volume_kg
         from api.workout_logs where client_id = $1 and completed_at >= now() - interval '30 days'`, [params.id]);
        const weight = await (0, db_1.q)(`select weight_kg, created_at from api.goal_profiles where client_id = $1 order by created_at desc limit 10`, [params.id]);
        return { workouts, sets, weight_history: weight };
    },
});
(0, http_1.route)({
    method: 'put',
    path: '/api/coach/clients/:id/targets',
    tag: 'Coach',
    summary: 'Approve or change a client\'s nutrition targets',
    auth: 'coach-approved',
    body: zod_1.z.object({
        energy_kcal: zod_1.z.coerce.number().min(500).max(8000),
        protein_g: zod_1.z.coerce.number().min(0).max(500),
        carb_g: zod_1.z.coerce.number().min(0).max(1000),
        fat_g: zod_1.z.coerce.number().min(0).max(400),
        fibre_g: zod_1.z.coerce.number().min(0).max(200).optional(),
        effective_from: zod_1.z.string().regex(/^\d{4}-\d{2}-\d{2}$/).default((0, util_1.today)()),
    }),
    handler: async ({ params, body, user }) => {
        await (0, domain_1.assertCoachOwnsClient)(user.id, params.id);
        const row = await (0, db_1.one)(`insert into api.nutrition_targets (client_id, coach_id, effective_from, energy_kcal, protein_g, carb_g, fat_g, fibre_g, source, approved_at, approved_by)
       values ($1,$2,$3,$4,$5,$6,$7,$8,'coach',now(),$2) returning *`, [params.id, user.id, body.effective_from, body.energy_kcal, body.protein_g, body.carb_g, body.fat_g, body.fibre_g ?? null]);
        return { target: row, message: 'Targets approved. The client sees them immediately.' };
    },
});
/* ------------------------------ plans ------------------------------ */
(0, http_1.route)({
    method: 'get',
    path: '/api/coach/plans',
    tag: 'Coach',
    summary: 'My plans',
    auth: 'coach-approved',
    handler: async ({ user }) => {
        const items = await (0, db_1.q)(`select * from api.plans where coach_id = $1 order by sort_order, price_cents`, [user.id]);
        return { items };
    },
});
(0, http_1.route)({
    method: 'post',
    path: '/api/coach/plans',
    tag: 'Coach',
    summary: 'Create a plan',
    auth: 'coach-approved',
    body: zod_1.z.object({
        name: zod_1.z.string().trim().min(2).max(120),
        description: zod_1.z.string().trim().max(1000).optional(),
        price_cents: zod_1.z.coerce.number().int().min(0).max(100_000_000),
        currency: zod_1.z.string().trim().length(3).default('EGP'),
        interval_months: zod_1.z.coerce.number().int().refine((v) => [1, 3, 6, 12].includes(v), 'Use 1, 3, 6 or 12'),
        sessions_per_month: zod_1.z.coerce.number().int().min(0).max(60).optional(),
        features: zod_1.z.array(zod_1.z.string().trim().max(120)).max(12).default([]),
        sort_order: zod_1.z.coerce.number().int().min(0).max(1000).default(0),
    }),
    handler: async ({ body, user }) => {
        const row = await (0, db_1.one)(`insert into api.plans (coach_id, name, description, price_cents, currency, interval_months, sessions_per_month, features, sort_order)
       values ($1,$2,$3,$4,$5,$6,$7,$8,$9) returning *`, [
            user.id,
            body.name,
            body.description ?? null,
            body.price_cents,
            body.currency.toUpperCase(),
            body.interval_months,
            body.sessions_per_month ?? null,
            body.features,
            body.sort_order,
        ]);
        return { plan: row };
    },
});
(0, http_1.route)({
    method: 'patch',
    path: '/api/coach/plans/:id',
    tag: 'Coach',
    summary: 'Edit a plan',
    auth: 'coach-approved',
    body: zod_1.z.object({
        name: zod_1.z.string().trim().min(2).max(120).optional(),
        description: zod_1.z.string().trim().max(1000).optional(),
        price_cents: zod_1.z.coerce.number().int().min(0).max(100_000_000).optional(),
        is_active: zod_1.z.boolean().optional(),
        features: zod_1.z.array(zod_1.z.string().trim().max(120)).max(12).optional(),
    }),
    handler: async ({ params, body, user }) => {
        await (0, domain_1.coachPlanOwned)(user.id, params.id);
        const row = await (0, db_1.one)(`update api.plans set
         name = coalesce($3, name), description = coalesce($4, description),
         price_cents = coalesce($5, price_cents), is_active = coalesce($6, is_active),
         features = coalesce($7, features), updated_at = now()
       where id = $1 and coach_id = $2 returning *`, [params.id, user.id, body.name ?? null, body.description ?? null, body.price_cents ?? null, body.is_active ?? null, body.features ?? null]);
        return { plan: row };
    },
});
(0, http_1.route)({
    method: 'delete',
    path: '/api/coach/plans/:id',
    tag: 'Coach',
    summary: 'Retire a plan (soft delete)',
    auth: 'coach-approved',
    handler: async ({ params, user }) => {
        await (0, domain_1.coachPlanOwned)(user.id, params.id);
        await (0, db_1.q)(`update api.plans set is_active = false, updated_at = now() where id = $1 and coach_id = $2`, [params.id, user.id]);
        return { status: 'retired', id: params.id };
    },
});
/* ------------------------------ workouts ------------------------------ */
(0, http_1.route)({
    method: 'get',
    path: '/api/coach/workouts',
    tag: 'Coach',
    summary: 'My workout templates',
    auth: 'coach-approved',
    handler: async ({ user }) => {
        const items = await (0, db_1.q)(`select w.*, (select count(*)::int from api.workout_exercises e where e.workout_id = w.id) as exercise_count
         from api.workouts w where w.coach_id = $1 order by w.created_at desc`, [user.id]);
        return { items };
    },
});
(0, http_1.route)({
    method: 'post',
    path: '/api/coach/workouts',
    tag: 'Coach',
    summary: 'Create a workout template with its exercises',
    auth: 'coach-approved',
    body: zod_1.z.object({
        title: zod_1.z.string().trim().min(2).max(120),
        description: zod_1.z.string().trim().max(1000).optional(),
        level: zod_1.z.enum(['beginner', 'intermediate', 'advanced']).default('intermediate'),
        duration_minutes: zod_1.z.coerce.number().int().min(5).max(300).optional(),
        cover_url: zod_1.z.string().trim().max(500).optional(),
        exercises: zod_1.z
            .array(zod_1.z.object({
            catalogue_id: zod_1.z.string().trim().max(40).optional(),
            name: zod_1.z.string().trim().min(2).max(120),
            sets: zod_1.z.coerce.number().int().min(1).max(20).default(3),
            reps: zod_1.z.string().trim().max(20).default('10'),
            rest_seconds: zod_1.z.coerce.number().int().min(0).max(600).default(60),
            target_muscle: zod_1.z.string().trim().max(60).optional(),
            video_url: zod_1.z.string().trim().max(500).optional(),
            notes: zod_1.z.string().trim().max(500).optional(),
        }))
            .max(40)
            .default([]),
    }),
    handler: async ({ body, user }) => {
        const workout = await (0, db_1.one)(`insert into api.workouts (coach_id, title, description, level, duration_minutes, cover_url)
       values ($1,$2,$3,$4,$5,$6) returning *`, [user.id, body.title, body.description ?? null, body.level, body.duration_minutes ?? null, body.cover_url ?? null]);
        const exercises = [];
        for (let i = 0; i < body.exercises.length; i++) {
            const e = body.exercises[i];
            exercises.push(await (0, db_1.one)(`insert into api.workout_exercises (workout_id, catalogue_id, name, sets, reps, rest_seconds, target_muscle, video_url, notes, position_index)
           values ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10) returning *`, [workout.id, e.catalogue_id ?? null, e.name, e.sets, e.reps, e.rest_seconds, e.target_muscle ?? null, e.video_url ?? null, e.notes ?? null, i]));
        }
        return { workout, exercises };
    },
});
(0, http_1.route)({
    method: 'get',
    path: '/api/coach/workouts/:id',
    tag: 'Coach',
    summary: 'One workout template with its exercises',
    auth: 'coach-approved',
    handler: async ({ params, user }) => {
        const workout = await (0, domain_1.workoutOwned)(user.id, params.id);
        const exercises = await (0, db_1.q)(`select * from api.workout_exercises where workout_id = $1 order by position_index, created_at`, [
            workout.id,
        ]);
        return { workout, exercises };
    },
});
(0, http_1.route)({
    method: 'patch',
    path: '/api/coach/workouts/:id',
    tag: 'Coach',
    summary: 'Edit a workout template',
    auth: 'coach-approved',
    body: zod_1.z.object({
        title: zod_1.z.string().trim().min(2).max(120).optional(),
        description: zod_1.z.string().trim().max(1000).optional(),
        level: zod_1.z.enum(['beginner', 'intermediate', 'advanced']).optional(),
        duration_minutes: zod_1.z.coerce.number().int().min(5).max(300).optional(),
        cover_url: zod_1.z.string().trim().max(500).optional(),
    }),
    handler: async ({ params, body, user }) => {
        await (0, domain_1.workoutOwned)(user.id, params.id);
        const row = await (0, db_1.one)(`update api.workouts set title = coalesce($3,title), description = coalesce($4,description),
         level = coalesce($5,level), duration_minutes = coalesce($6,duration_minutes),
         cover_url = coalesce($7,cover_url), updated_at = now()
       where id = $1 and coach_id = $2 returning *`, [params.id, user.id, body.title ?? null, body.description ?? null, body.level ?? null, body.duration_minutes ?? null, body.cover_url ?? null]);
        return { workout: row };
    },
});
(0, http_1.route)({
    method: 'delete',
    path: '/api/coach/workouts/:id',
    tag: 'Coach',
    summary: 'Delete a workout template',
    auth: 'coach-approved',
    handler: async ({ params, user }) => {
        await (0, domain_1.workoutOwned)(user.id, params.id);
        await (0, db_1.q)(`delete from api.workouts where id = $1 and coach_id = $2`, [params.id, user.id]);
        return { status: 'deleted', id: params.id };
    },
});
(0, http_1.route)({
    method: 'post',
    path: '/api/coach/workouts/:id/exercises',
    tag: 'Coach',
    summary: 'Add an exercise to a workout template',
    auth: 'coach-approved',
    body: zod_1.z.object({
        catalogue_id: zod_1.z.string().trim().max(40).optional(),
        name: zod_1.z.string().trim().min(2).max(120),
        sets: zod_1.z.coerce.number().int().min(1).max(20).default(3),
        reps: zod_1.z.string().trim().max(20).default('10'),
        rest_seconds: zod_1.z.coerce.number().int().min(0).max(600).default(60),
        target_muscle: zod_1.z.string().trim().max(60).optional(),
        video_url: zod_1.z.string().trim().max(500).optional(),
        notes: zod_1.z.string().trim().max(500).optional(),
    }),
    handler: async ({ params, body, user }) => {
        await (0, domain_1.workoutOwned)(user.id, params.id);
        const pos = await (0, db_1.one)(`select coalesce(max(position_index) + 1, 0) as next from api.workout_exercises where workout_id = $1`, [params.id]);
        const row = await (0, db_1.one)(`insert into api.workout_exercises (workout_id, catalogue_id, name, sets, reps, rest_seconds, target_muscle, video_url, notes, position_index)
       values ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10) returning *`, [params.id, body.catalogue_id ?? null, body.name, body.sets, body.reps, body.rest_seconds, body.target_muscle ?? null, body.video_url ?? null, body.notes ?? null, pos?.next ?? 0]);
        return { exercise: row };
    },
});
(0, http_1.route)({
    method: 'delete',
    path: '/api/coach/workouts/:id/exercises/:exerciseId',
    tag: 'Coach',
    summary: 'Remove an exercise from a workout template',
    auth: 'coach-approved',
    handler: async ({ params, user }) => {
        await (0, domain_1.workoutOwned)(user.id, params.id);
        const rows = await (0, db_1.q)(`delete from api.workout_exercises where id = $1 and workout_id = $2 returning id`, [
            params.exerciseId,
            params.id,
        ]);
        if (!rows.length)
            throw (0, util_1.notFound)('No such exercise in that workout');
        return { status: 'deleted', id: rows[0].id };
    },
});
/* ------------------------------ assignments + programmes ------------------------------ */
(0, http_1.route)({
    method: 'post',
    path: '/api/coach/assignments',
    tag: 'Coach',
    summary: 'Assign a workout to a client on a date',
    auth: 'coach-approved',
    body: zod_1.z.object({
        workout_id: uuid,
        client_id: uuid,
        scheduled_for: zod_1.z.string().regex(/^\d{4}-\d{2}-\d{2}$/).default((0, util_1.today)()),
    }),
    handler: async ({ body, user }) => {
        await (0, domain_1.assertCoachOwnsClient)(user.id, body.client_id);
        await (0, domain_1.workoutOwned)(user.id, body.workout_id);
        const row = await (0, db_1.one)(`insert into api.workout_assignments (workout_id, client_id, coach_id, scheduled_for)
       values ($1,$2,$3,$4) returning *`, [body.workout_id, body.client_id, user.id, body.scheduled_for]);
        return { assignment: row };
    },
});
(0, http_1.route)({
    method: 'get',
    path: '/api/coach/assignments',
    tag: 'Coach',
    summary: 'Assignments I handed out',
    auth: 'coach-approved',
    query: zod_1.z.object({ client_id: uuid.optional(), status: zod_1.z.enum(['scheduled', 'in_progress', 'done', 'skipped']).optional() }),
    handler: async ({ query, user }) => {
        const params = [user.id];
        const where = [`a.coach_id = $1`];
        if (query.client_id) {
            params.push(query.client_id);
            where.push(`a.client_id = $${params.length}`);
        }
        if (query.status) {
            params.push(query.status);
            where.push(`a.status = $${params.length}`);
        }
        const items = await (0, db_1.q)(`select a.*, w.title, u.full_name as client_name from api.workout_assignments a
         join api.workouts w on w.id = a.workout_id join api.users u on u.id = a.client_id
        where ${where.join(' and ')} order by a.scheduled_for desc limit 100`, params);
        return { items };
    },
});
(0, http_1.route)({
    method: 'get',
    path: '/api/coach/programs',
    tag: 'Coach',
    summary: 'Programmes I built',
    auth: 'coach-approved',
    handler: async ({ user }) => {
        const items = await (0, db_1.q)(`select p.*, u.full_name as client_name from api.training_programs p left join api.users u on u.id = p.client_id
        where p.coach_id = $1 order by p.created_at desc`, [user.id]);
        return { items };
    },
});
(0, http_1.route)({
    method: 'post',
    path: '/api/coach/programs',
    tag: 'Coach',
    summary: 'Create a programme (optionally for one client)',
    auth: 'coach-approved',
    body: zod_1.z.object({
        title: zod_1.z.string().trim().min(2).max(120),
        goal: zod_1.z.string().trim().max(80).optional(),
        weeks: zod_1.z.coerce.number().int().min(1).max(52).default(4),
        notes: zod_1.z.string().trim().max(2000).optional(),
        client_id: uuid.optional(),
    }),
    handler: async ({ body, user }) => {
        if (body.client_id)
            await (0, domain_1.assertCoachOwnsClient)(user.id, body.client_id);
        const row = await (0, db_1.one)(`insert into api.training_programs (coach_id, client_id, title, goal, weeks, notes)
       values ($1,$2,$3,$4,$5,$6) returning *`, [user.id, body.client_id ?? null, body.title, body.goal ?? null, body.weeks, body.notes ?? null]);
        return { program: row };
    },
});
(0, http_1.route)({
    method: 'post',
    path: '/api/coach/programs/:id/days',
    tag: 'Coach',
    summary: 'Add a day to a programme',
    auth: 'coach-approved',
    body: zod_1.z.object({
        week_index: zod_1.z.coerce.number().int().min(1).max(52).default(1),
        day_of_week: zod_1.z.coerce.number().int().min(1).max(7),
        workout_id: uuid.optional(),
        label: zod_1.z.string().trim().max(60).optional(),
    }),
    handler: async ({ params, body, user }) => {
        const program = await (0, db_1.one)(`select * from api.training_programs where id = $1 and coach_id = $2`, [params.id, user.id]);
        if (!program)
            throw (0, util_1.notFound)('No such programme for this coach');
        if (body.workout_id)
            await (0, domain_1.workoutOwned)(user.id, body.workout_id);
        const row = await (0, db_1.one)(`insert into api.program_days (program_id, week_index, day_of_week, workout_id, label)
       values ($1,$2,$3,$4,$5) returning *`, [params.id, body.week_index, body.day_of_week, body.workout_id ?? null, body.label ?? null]);
        return { day: row };
    },
});
(0, http_1.route)({
    method: 'post',
    path: '/api/coach/programs/:id/assign',
    tag: 'Coach',
    summary: 'Give a programme to a client',
    auth: 'coach-approved',
    body: zod_1.z.object({ client_id: uuid }),
    handler: async ({ params, body, user }) => {
        await (0, domain_1.assertCoachOwnsClient)(user.id, body.client_id);
        const row = await (0, db_1.one)(`update api.training_programs set client_id = $3, is_active = true, updated_at = now()
        where id = $1 and coach_id = $2 returning *`, [params.id, user.id, body.client_id]);
        if (!row)
            throw (0, util_1.notFound)('No such programme for this coach');
        return { program: row };
    },
});
/* ------------------------------ sessions ------------------------------ */
(0, http_1.route)({
    method: 'get',
    path: '/api/coach/sessions',
    tag: 'Coach',
    summary: 'Sessions on my calendar',
    auth: 'coach-approved',
    query: zod_1.z.object({ when: zod_1.z.enum(['upcoming', 'past', 'all']).default('upcoming') }),
    handler: async ({ query, user }) => {
        const filter = query.when === 'upcoming' ? `and s.starts_at >= now()` : query.when === 'past' ? `and s.starts_at < now()` : '';
        const items = await (0, db_1.q)(`select s.*, u.full_name as client_name from api.sessions s join api.users u on u.id = s.client_id
        where s.coach_id = $1 ${filter} order by s.starts_at desc limit 100`, [user.id]);
        return { items };
    },
});
(0, http_1.route)({
    method: 'post',
    path: '/api/coach/sessions',
    tag: 'Coach',
    summary: 'Book a session with a client',
    auth: 'coach-approved',
    body: zod_1.z.object({
        client_id: uuid,
        starts_at: zod_1.z.string().datetime(),
        ends_at: zod_1.z.string().datetime(),
        title: zod_1.z.string().trim().max(120).optional(),
        location: zod_1.z.string().trim().max(200).optional(),
        notes: zod_1.z.string().trim().max(1000).optional(),
    }),
    handler: async ({ body, user }) => {
        await (0, domain_1.assertCoachOwnsClient)(user.id, body.client_id);
        if (new Date(body.ends_at) <= new Date(body.starts_at))
            throw (0, util_1.badRequest)('ends_at must be after starts_at');
        const row = await (0, db_1.one)(`insert into api.sessions (client_id, coach_id, title, starts_at, ends_at, location, notes)
       values ($1,$2,$3,$4,$5,$6,$7) returning *`, [body.client_id, user.id, body.title ?? null, body.starts_at, body.ends_at, body.location ?? null, body.notes ?? null]);
        return { session: row };
    },
});
(0, http_1.route)({
    method: 'patch',
    path: '/api/coach/sessions/:id',
    tag: 'Coach',
    summary: 'Update a session (status, notes, time)',
    auth: 'coach-approved',
    body: zod_1.z.object({
        status: zod_1.z.enum(['scheduled', 'completed', 'canceled', 'no_show']).optional(),
        starts_at: zod_1.z.string().datetime().optional(),
        ends_at: zod_1.z.string().datetime().optional(),
        notes: zod_1.z.string().trim().max(1000).optional(),
    }),
    handler: async ({ params, body, user }) => {
        const row = await (0, db_1.one)(`update api.sessions set status = coalesce($3,status), starts_at = coalesce($4,starts_at),
         ends_at = coalesce($5,ends_at), notes = coalesce($6,notes), updated_at = now()
       where id = $1 and coach_id = $2 returning *`, [params.id, user.id, body.status ?? null, body.starts_at ?? null, body.ends_at ?? null, body.notes ?? null]);
        if (!row)
            throw (0, util_1.notFound)('No such session');
        return { session: row };
    },
});
/* ------------------------------ meals library ------------------------------ */
(0, http_1.route)({
    method: 'get',
    path: '/api/coach/meals',
    tag: 'Coach',
    summary: 'My meal library',
    auth: 'coach-approved',
    query: zod_1.z.object({ q: zod_1.z.string().trim().max(80).optional() }),
    handler: async ({ query, user }) => {
        const params = [user.id];
        let clause = '';
        if (query.q) {
            params.push(`%${query.q}%`);
            clause = `and (name ilike $${params.length} or name_ar ilike $${params.length})`;
        }
        const items = await (0, db_1.q)(`select * from api.meals where coach_id = $1 ${clause} order by name`, params);
        return { items };
    },
});
(0, http_1.route)({
    method: 'post',
    path: '/api/coach/meals',
    tag: 'Coach',
    summary: 'Add a meal to my library',
    auth: 'coach-approved',
    body: zod_1.z.object({
        name: zod_1.z.string().trim().min(1).max(120),
        name_ar: zod_1.z.string().trim().max(120).optional(),
        kcal: zod_1.z.coerce.number().min(0).max(5000).optional(),
        protein_g: zod_1.z.coerce.number().min(0).max(500).optional(),
        carbs_g: zod_1.z.coerce.number().min(0).max(500).optional(),
        fat_g: zod_1.z.coerce.number().min(0).max(500).optional(),
        category: zod_1.z.string().trim().max(60).optional(),
        photo_url: zod_1.z.string().trim().max(500).optional(),
    }),
    handler: async ({ body, user }) => {
        const row = await (0, db_1.one)(`insert into api.meals (coach_id, name, name_ar, kcal, protein_g, carbs_g, fat_g, category, photo_url)
       values ($1,$2,$3,$4,$5,$6,$7,$8,$9) returning *`, [
            user.id,
            body.name,
            body.name_ar ?? null,
            body.kcal ?? null,
            body.protein_g ?? null,
            body.carbs_g ?? null,
            body.fat_g ?? null,
            body.category ?? null,
            body.photo_url ?? null,
        ]);
        return { meal: row };
    },
});
(0, http_1.route)({
    method: 'patch',
    path: '/api/coach/meals/:id',
    tag: 'Coach',
    summary: 'Edit a meal in my library',
    auth: 'coach-approved',
    body: zod_1.z.object({
        name: zod_1.z.string().trim().min(1).max(120).optional(),
        name_ar: zod_1.z.string().trim().max(120).optional(),
        kcal: zod_1.z.coerce.number().min(0).max(5000).optional(),
        protein_g: zod_1.z.coerce.number().min(0).max(500).optional(),
        carbs_g: zod_1.z.coerce.number().min(0).max(500).optional(),
        fat_g: zod_1.z.coerce.number().min(0).max(500).optional(),
        category: zod_1.z.string().trim().max(60).optional(),
        photo_url: zod_1.z.string().trim().max(500).optional(),
    }),
    handler: async ({ params, body, user }) => {
        const row = await (0, db_1.one)(`update api.meals set
         name = coalesce($3,name), name_ar = coalesce($4,name_ar), kcal = coalesce($5,kcal),
         protein_g = coalesce($6,protein_g), carbs_g = coalesce($7,carbs_g), fat_g = coalesce($8,fat_g),
         category = coalesce($9,category), photo_url = coalesce($10,photo_url), updated_at = now()
       where id = $1 and coach_id = $2 returning *`, [
            params.id,
            user.id,
            body.name ?? null,
            body.name_ar ?? null,
            body.kcal ?? null,
            body.protein_g ?? null,
            body.carbs_g ?? null,
            body.fat_g ?? null,
            body.category ?? null,
            body.photo_url ?? null,
        ]);
        if (!row)
            throw (0, util_1.notFound)('No such meal in your library');
        return { meal: row };
    },
});
(0, http_1.route)({
    method: 'delete',
    path: '/api/coach/meals/:id',
    tag: 'Coach',
    summary: 'Remove a meal from my library',
    auth: 'coach-approved',
    handler: async ({ params, user }) => {
        const rows = await (0, db_1.q)(`delete from api.meals where id = $1 and coach_id = $2 returning id`, [params.id, user.id]);
        if (!rows.length)
            throw (0, util_1.notFound)('No such meal in your library');
        return { status: 'deleted', id: rows[0].id };
    },
});
/* ------------------------------ form checks + chat ------------------------------ */
(0, http_1.route)({
    method: 'get',
    path: '/api/coach/form-checks',
    tag: 'Coach',
    summary: 'Form-check clips sent to me',
    auth: 'coach-approved',
    query: zod_1.z.object({ status: zod_1.z.enum(['pending', 'reviewed']).optional() }),
    handler: async ({ query, user }) => {
        const params = [user.id];
        let clause = '';
        if (query.status) {
            params.push(query.status);
            clause = `and f.status = $${params.length}`;
        }
        const items = await (0, db_1.q)(`select f.*, u.full_name as client_name from api.form_checks f join api.users u on u.id = f.client_id
        where f.coach_id = $1 ${clause} order by f.created_at desc limit 100`, params);
        return { items };
    },
});
(0, http_1.route)({
    method: 'post',
    path: '/api/coach/form-checks/:id/reply',
    tag: 'Coach',
    summary: 'Answer a form-check clip',
    auth: 'coach-approved',
    body: zod_1.z.object({ reply: zod_1.z.string().trim().min(1).max(2000) }),
    handler: async ({ params, body, user }) => {
        const row = await (0, db_1.one)(`update api.form_checks set reply = $3, replied_at = now(), status = 'reviewed'
        where id = $1 and coach_id = $2 returning *`, [params.id, user.id, body.reply]);
        if (!row)
            throw (0, util_1.notFound)('No such form check');
        return { form_check: row };
    },
});
(0, http_1.route)({
    method: 'get',
    path: '/api/coach/chat/:clientId',
    tag: 'Coach',
    summary: 'Messages with one client',
    auth: 'coach-approved',
    query: zod_1.z.object({ before: zod_1.z.string().datetime().optional(), limit: zod_1.z.coerce.number().int().min(1).max(100).default(50) }),
    handler: async ({ params, query, user }) => {
        await (0, domain_1.assertCoachOwnsClient)(user.id, params.clientId);
        const args = [params.clientId, user.id];
        let clause = '';
        if (query.before) {
            args.push(query.before);
            clause = `and created_at < $${args.length}`;
        }
        const items = await (0, db_1.q)(`select * from api.chat_messages where client_id = $1 and coach_id = $2 ${clause} order by created_at desc limit ${query.limit}`, args);
        await (0, db_1.q)(`update api.chat_messages set read_at = now() where client_id = $1 and coach_id = $2 and sender_id <> $2 and read_at is null`, [params.clientId, user.id]);
        return { items: items.reverse() };
    },
});
(0, http_1.route)({
    method: 'post',
    path: '/api/coach/chat/:clientId',
    tag: 'Coach',
    summary: 'Send a message to one client',
    auth: 'coach-approved',
    body: zod_1.z.object({
        body: zod_1.z.string().trim().min(1).max(2000),
        attachment_url: zod_1.z.string().trim().max(500).optional(),
        attachment_type: zod_1.z.enum(['image', 'video']).optional(),
    }),
    handler: async ({ params, body, user }) => {
        await (0, domain_1.assertCoachOwnsClient)(user.id, params.clientId);
        const row = await (0, db_1.one)(`insert into api.chat_messages (client_id, coach_id, sender_id, body, attachment_url, attachment_type)
       values ($1,$2,$3,$4,$5,$6) returning *`, [params.clientId, user.id, user.id, body.body, body.attachment_url ?? null, body.attachment_type ?? null]);
        return { message: row };
    },
});
/* ------------------------------ money ------------------------------ */
(0, http_1.route)({
    method: 'get',
    path: '/api/coach/subscriptions',
    tag: 'Coach',
    summary: 'Subscriptions my clients hold',
    auth: 'coach-approved',
    handler: async ({ user }) => {
        const items = await (0, db_1.q)(`select s.id, s.status, s.started_at, s.current_period_end, u.full_name as client_name, u.email as client_email,
              p.name as plan_name, p.price_cents, p.currency
         from api.subscriptions s join api.users u on u.id = s.client_id join api.plans p on p.id = s.plan_id
        where s.coach_id = $1 order by s.created_at desc`, [user.id]);
        return { items };
    },
});
(0, http_1.route)({
    method: 'get',
    path: '/api/coach/earnings',
    tag: 'Coach',
    summary: 'My gross, the platform commission, and my net',
    auth: 'coach-approved',
    handler: async ({ user }) => {
        const rates = await (0, domain_1.commission)();
        const coach = await (0, db_1.one)(`select commission_percent from api.coaches where user_id = $1`, [user.id]);
        const percent = Number(coach?.commission_percent ?? rates.coach_subscription_percent);
        const totals = await (0, db_1.one)(`select coalesce(sum(amount_cents),0)::bigint as gross_cents, count(*)::int as payments
         from api.payments where coach_id = $1 and status = 'paid'`, [user.id]);
        const gross = Number(totals?.gross_cents ?? 0);
        const commissionCents = Math.round((gross * percent) / 100);
        const monthly = await (0, db_1.q)(`select to_char(date_trunc('month', created_at), 'YYYY-MM') as month,
              coalesce(sum(amount_cents),0)::bigint as gross_cents, count(*)::int as payments
         from api.payments where coach_id = $1 and status = 'paid' group by 1 order by 1 desc limit 12`, [user.id]);
        return {
            commission_percent: percent,
            currency: 'EGP',
            gross_cents: gross,
            commission_cents: commissionCents,
            net_cents: gross - commissionCents,
            payments: Number(totals?.payments ?? 0),
            monthly,
        };
    },
});
(0, http_1.route)({
    method: 'get',
    path: '/api/coach/home',
    tag: 'Coach',
    summary: 'Everything the coach home screen shows',
    auth: 'coach-approved',
    handler: async ({ user }) => {
        const clients = await (0, db_1.one)(`select count(*)::int as active from api.subscriptions where coach_id = $1 and status = 'active'`, [user.id]);
        const pending = await (0, db_1.one)(`select count(*)::int as pending from api.subscriptions where coach_id = $1 and status = 'pending'`, [user.id]);
        const todaySessions = await (0, db_1.q)(`select s.id, s.title, s.starts_at, s.ends_at, s.status, u.full_name as client_name
         from api.sessions s join api.users u on u.id = s.client_id
        where s.coach_id = $1 and s.starts_at::date = current_date and s.status = 'scheduled'
        order by s.starts_at`, [user.id]);
        const unread = await (0, db_1.one)(`select count(*)::text as count from api.chat_messages where coach_id = $1 and sender_id <> $1 and read_at is null`, [user.id]);
        const formChecks = await (0, db_1.one)(`select count(*)::text as count from api.form_checks where coach_id = $1 and status = 'pending'`, [user.id]);
        return {
            clients,
            pending_subscriptions: Number(pending?.pending ?? 0),
            today_sessions: todaySessions,
            unread_messages: Number(unread?.count ?? 0),
            form_checks_waiting: Number(formChecks?.count ?? 0),
        };
    },
});
(0, http_1.route)({
    method: 'get',
    path: '/api/coach/conversations',
    tag: 'Coach',
    summary: 'Conversations list: last message and unread count per client',
    auth: 'coach-approved',
    handler: async ({ user }) => {
        const items = await (0, db_1.q)(`select m.client_id, u.full_name as client_name, u.avatar_url,
              (array_agg(m.body order by m.created_at desc))[1] as last_message,
              max(m.created_at) as last_at,
              count(*) filter (where m.sender_id <> $1 and m.read_at is null)::int as unread
         from api.chat_messages m join api.users u on u.id = m.client_id
        where m.coach_id = $1
        group by m.client_id, u.full_name, u.avatar_url
        order by last_at desc`, [user.id]);
        return { items };
    },
});
