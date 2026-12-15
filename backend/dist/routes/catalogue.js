"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
const zod_1 = require("zod");
const db_1 = require("../db");
const util_1 = require("../util");
const http_1 = require("../http");
const domain_1 = require("../domain");
/**
 * Whose private meal library the caller may read.
 *
 * A coach sees his own; a client sees his coach's. Nobody else: the meal id is
 * not a capability, and a coach's library is his working material, not public
 * catalogue data.
 */
async function allowedMealCoachId(user) {
    if (!user)
        return null;
    if (user.role === 'coach' || user.role === 'admin')
        return user.id;
    return (0, domain_1.myCoachId)(user.id);
}
const util_2 = require("../util");
const listQuery = zod_1.z.object({
    q: zod_1.z.string().trim().max(80).optional(),
    body_part: zod_1.z.string().trim().max(40).optional(),
    equipment: zod_1.z.string().trim().max(40).optional(),
    target_muscle: zod_1.z.string().trim().max(40).optional(),
    page: zod_1.z.coerce.number().int().min(1).default(1),
    limit: zod_1.z.coerce.number().int().min(1).max(100).default(20),
});
(0, http_1.route)({
    method: 'get',
    path: '/api/catalogue/exercises',
    tag: 'Catalogue',
    summary: 'Search the exercise catalogue (1322 exercises)',
    auth: 'any',
    query: listQuery,
    handler: async ({ query }) => {
        const { page, limit, offset } = (0, util_2.pagination)(query);
        const where = [];
        const params = [];
        if (query.q) {
            params.push(`%${query.q}%`);
            where.push(`(name ilike $${params.length} or target_muscle ilike $${params.length})`);
        }
        if (query.body_part) {
            params.push(query.body_part);
            where.push(`body_part = $${params.length}`);
        }
        if (query.equipment) {
            params.push(query.equipment);
            where.push(`equipment = $${params.length}`);
        }
        if (query.target_muscle) {
            params.push(query.target_muscle);
            where.push(`target_muscle = $${params.length}`);
        }
        const clause = where.length ? `where ${where.join(' and ')}` : '';
        const total = await (0, db_1.one)(`select count(*)::text as count from api.exercise_catalogue ${clause}`, params);
        const items = await (0, db_1.q)(`select id, name, body_part, equipment, target_muscle, secondary_muscles, category, difficulty, media_path, is_hold, is_assisted, track_by, needs_kit, source, source_license
         from api.exercise_catalogue ${clause}
        order by name asc
        limit ${limit} offset ${offset}`, params);
        return (0, util_2.list)(items, Number(total?.count ?? 0), page, limit);
    },
});
(0, http_1.route)({
    method: 'get',
    path: '/api/catalogue/exercises/:id',
    tag: 'Catalogue',
    summary: 'One exercise with its instructions',
    auth: 'any',
    // A catalogue id is the dataset's own ('0001'), not a uuid. Declaring it here
    // is what tells the router not to hold it to the uuid rule that keeps a bad
    // id out of Postgres on the tables that do use uuids.
    params: zod_1.z.object({ id: zod_1.z.string().trim().min(1).max(64) }),
    handler: async ({ params }) => {
        const row = await (0, db_1.one)(`select * from api.exercise_catalogue where id = $1`, [params.id]);
        if (!row)
            throw (0, util_1.notFound)('No exercise with that id');
        return { exercise: row };
    },
});
(0, http_1.route)({
    method: 'get',
    path: '/api/catalogue/meta',
    tag: 'Catalogue',
    summary: 'Filter values for the catalogue screens',
    auth: 'any',
    handler: async () => {
        const bodyParts = await (0, db_1.q)(`select body_part as value, count(*)::int as count from api.exercise_catalogue group by 1 order by 2 desc`);
        const equipment = await (0, db_1.q)(`select equipment as value, count(*)::int as count from api.exercise_catalogue group by 1 order by 2 desc`);
        const muscles = await (0, db_1.q)(`select target_muscle as value, count(*)::int as count from api.exercise_catalogue group by 1 order by 2 desc`);
        return { body_parts: bodyParts, equipment, target_muscles: muscles };
    },
});
(0, http_1.route)({
    method: 'get',
    path: '/api/catalogue/meals',
    tag: 'Catalogue',
    summary: 'Meal library (public meals plus my coach\'s own meals)',
    auth: 'any',
    query: zod_1.z.object({
        q: zod_1.z.string().trim().max(80).optional(),
        coach_id: zod_1.z.string().uuid().optional(),
        page: zod_1.z.coerce.number().int().min(1).default(1),
        limit: zod_1.z.coerce.number().int().min(1).max(100).default(20),
    }),
    handler: async ({ query, user }) => {
        const { page, limit, offset } = (0, util_2.pagination)(query);
        const params = [];
        const where = [];
        // A coach_id in the query is only honoured when it is the caller's own
        // library; otherwise the answer is public meals alone.
        const own = await allowedMealCoachId(user);
        let coachId = query.coach_id ?? null;
        if (coachId && coachId !== own)
            coachId = null;
        if (!coachId)
            coachId = own;
        if (coachId) {
            params.push(coachId);
            where.push(`(is_public or coach_id = $${params.length})`);
        }
        else {
            where.push(`is_public`);
        }
        if (query.q) {
            params.push(`%${query.q}%`);
            where.push(`(name ilike $${params.length} or name_ar ilike $${params.length})`);
        }
        const clause = `where ${where.join(' and ')}`;
        const total = await (0, db_1.one)(`select count(*)::text as count from api.meals ${clause}`, params);
        const items = await (0, db_1.q)(`select id, coach_id, name, name_ar, kcal, protein_g, carbs_g, fat_g, photo_url, category
         from api.meals ${clause} order by name asc limit ${limit} offset ${offset}`, params);
        return (0, util_2.list)(items, Number(total?.count ?? 0), page, limit);
    },
});
(0, http_1.route)({
    method: 'get',
    path: '/api/catalogue/meals/:id',
    tag: 'Catalogue',
    summary: 'One meal from the library',
    auth: 'any',
    handler: async ({ params, user }) => {
        const row = await (0, db_1.one)(`select * from api.meals where id = $1`, [params.id]);
        // A private meal belongs to the coach who wrote it and the clients he
        // trains; the id alone is not permission to read it.
        if (row && !row.is_public) {
            const own = await allowedMealCoachId(user);
            if (!own || row.coach_id !== own)
                throw (0, util_1.notFound)('No meal with that id');
        }
        if (!row)
            throw (0, util_1.notFound)('No meal with that id');
        return { meal: row };
    },
});
(0, http_1.route)({
    method: 'get',
    path: '/api/catalogue/foods',
    tag: 'Catalogue',
    summary: 'Search foods by name or barcode (the meal screens)',
    auth: 'any',
    query: zod_1.z.object({
        q: zod_1.z.string().trim().max(80).optional(),
        barcode: zod_1.z.string().trim().max(40).optional(),
        page: zod_1.z.coerce.number().int().min(1).default(1),
        limit: zod_1.z.coerce.number().int().min(1).max(100).default(20),
    }),
    handler: async ({ query }) => {
        const { page, limit, offset } = (0, util_2.pagination)(query);
        const where = [];
        const params = [];
        if (query.barcode) {
            params.push(query.barcode);
            where.push(`barcode = $${params.length}`);
        }
        // One parameter holds what he typed; the wildcards are added in SQL so the
        // same value can rank the results without a second placeholder.
        let rank = '';
        if (query.q) {
            params.push(query.q);
            const n = `$${params.length}`;
            where.push(`(name ilike '%' || ${n} || '%' or name_ar ilike '%' || ${n} || '%')`);
            // A search shows the food that starts with what he typed first, then the
            // shorter, plainer names: "chicken" opens on chicken, not on a restaurant
            // platter that happens to sort first alphabetically.
            // coalesce, because a food with no Arabic name makes the second test
            // null, and a desc sort puts nulls first: the untranslated rows would
            // have jumped the queue.
            rank = `(coalesce(name ilike ${n} || '%', false) or coalesce(name_ar ilike ${n} || '%', false)) desc, length(name), `;
        }
        const clause = where.length ? `where ${where.join(' and ')}` : '';
        const total = await (0, db_1.one)(`select count(*)::text as count from api.foods ${clause}`, params);
        const order = `order by ${rank}name`;
        const items = await (0, db_1.q)(`select id, name, name_ar, barcode, kcal, protein_g, carbs_g, fat_g, fibre_g, sugar_g, source
         from api.foods ${clause} ${order} limit ${limit} offset ${offset}`, params);
        return (0, util_2.list)(items, Number(total?.count ?? 0), page, limit);
    },
});
(0, http_1.route)({
    method: 'get',
    path: '/api/catalogue/terms',
    tag: 'Catalogue',
    summary: 'Attribution lines the credits screen shows',
    auth: 'any',
    handler: async () => {
        const items = await (0, db_1.q)(`select source, source_license, count(*)::int as exercises, min(source_attribution) as attribution
         from api.exercise_catalogue
        group by source, source_license order by exercises desc`);
        return { items };
    },
});
