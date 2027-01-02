import { z } from 'zod';
import { one, q } from '../db';
import { notFound } from '../util';
import { Ctx, route } from '../http';
import { myCoachId } from '../domain';

/**
 * Whose private meal library the caller may read.
 *
 * A coach sees his own; a client sees his coach's. Nobody else: the meal id is
 * not a capability, and a coach's library is his working material, not public
 * catalogue data.
 */
async function allowedMealCoachId(user: { id: string; role: string } | null): Promise<string | null> {
  if (!user) return null;
  if (user.role === 'coach' || user.role === 'admin') return user.id;
  return myCoachId(user.id);
}
import { list, pagination } from '../util';

const listQuery = z.object({
  q: z.string().trim().max(80).optional(),
  body_part: z.string().trim().max(40).optional(),
  equipment: z.string().trim().max(40).optional(),
  target_muscle: z.string().trim().max(40).optional(),
  page: z.coerce.number().int().min(1).default(1),
  // The picker in the client app holds a whole page of the catalogue at once
  // and filters it on the phone, so it asks for more than the shared cap.
  limit: z.coerce.number().int().min(1).max(500).default(20),
  // A coach build already on a phone pages by offset instead of page. The query
  // is parsed strictly, so an unknown key is a 400 and the picker reports that
  // the catalogue did not load; accepting the offset is what keeps that build
  // reading the catalogue without a new APK.
  offset: z.coerce.number().int().min(0).optional(),
});

route({
  method: 'get',
  path: '/api/catalogue/exercises',
  tag: 'Catalogue',
  summary: 'Search the exercise catalogue',
  auth: 'any',
  query: listQuery,
  cacheTtlMs: 60_000,
  handler: async ({ query }: Ctx) => {
    // Not the shared pagination: it clamps every route to 100 rows, which is
    // what turned the picker's 500 into a 400 before the request reached
    // Postgres. This is reference data behind a one-minute cache, so the wider
    // page is paid once.
    const page = Math.max(1, Number(query.page ?? 1) || 1);
    const limit = Math.min(500, Math.max(1, Number(query.limit ?? 20) || 20));
    const offset =
      query.offset === undefined ? (page - 1) * limit : Math.max(0, Number(query.offset) || 0);
    // Only the catalogue the apps show. The set that came before it keeps its
    // rows and its ids, and old workouts still resolve against it by id, but it
    // is not searchable.
    const where: string[] = ['is_visible'];
    const params: unknown[] = [];
    if (query.q) {
      params.push(`%${query.q}%`);
      where.push(
        `(name ilike $${params.length} or name_ar ilike $${params.length}` +
          ` or target_muscle ilike $${params.length})`,
      );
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

    const total = await one<{ count: string }>(
      `select count(*)::text as count from api.exercise_catalogue c
        where ${where.map((w) => w.replace(/\b(name|target_muscle|body_part|equipment)\b/g, 'c.$1')).join(' and ')}`,
      params,
    );
    const items = await q<any>(
      `select c.id, c.source_id, c.name, c.name_ar, c.body_part, c.equipment,
              c.target_muscle, c.secondary_muscles, c.secondary_muscles_ar, c.category,
              c.description, c.description_ar, c.instructions, c.instructions_ar,
              c.media_path, c.media_clip_path, c.muscle_map, c.is_hold, c.is_assisted,
              c.track_by, c.needs_kit, c.is_variant, c.variant_of, c.source, c.source_license,
              bp.label_ar as body_part_ar, eq.label_ar as equipment_ar,
              tg.label_ar as target_muscle_ar
         from api.exercise_catalogue c
         left join api.exercise_taxonomy bp on bp.kind = 'body_part' and bp.key = c.body_part
         left join api.exercise_taxonomy eq on eq.kind = 'equipment' and eq.key = c.equipment
         left join api.exercise_taxonomy tg on tg.kind = 'target' and tg.key = c.target_muscle
        where ${where.map((w) => w.replace(/\b(name|target_muscle|body_part|equipment)\b/g, 'c.$1')).join(' and ')}
        order by coalesce(c.name_ar, c.name) asc
        limit ${limit} offset ${offset}`,
      params,
    );
    return list(items, Number(total?.count ?? 0), page, limit);
  },
});

route({
  method: 'get',
  path: '/api/catalogue/exercises/:id',
  tag: 'Catalogue',
  summary: 'One exercise with its instructions',
  auth: 'any',
  cacheTtlMs: 300_000,
  // A catalogue id is the dataset's own ('0001'), not a uuid. Declaring it here
  // is what tells the router not to hold it to the uuid rule that keeps a bad
  // id out of Postgres on the tables that do use uuids.
  params: z.object({ id: z.string().trim().min(1).max(64) }),
  handler: async ({ params }: Ctx) => {
    // Not filtered by is_visible: a workout saved before the new catalogue
    // still points at the exercise it was built with, and that page has to
    // open. The library is the surface that only shows the current set.
    const row = await one<any>(`select * from api.exercise_catalogue where id = $1`, [params.id]);
    if (!row) throw notFound('No exercise with that id');
    return { exercise: row };
  },
});

route({
  method: 'get',
  path: '/api/catalogue/meta',
  tag: 'Catalogue',
  summary: 'Filter values for the catalogue screens',
  auth: 'any',
  cacheTtlMs: 300_000,
  handler: async () => {
    // Only the visible set, with the Arabic label the filters read out. The
    // labels come from the catalogue's own taxonomy, not from a copy here.
    const bodyParts = await q<any>(
      `select c.body_part as value, t.label_ar, count(*)::int as count
         from api.exercise_catalogue c
         left join api.exercise_taxonomy t on t.kind = 'body_part' and t.key = c.body_part
        where c.is_visible group by 1, 2 order by 3 desc`,
    );
    const equipment = await q<any>(
      `select c.equipment as value, t.label_ar, count(*)::int as count
         from api.exercise_catalogue c
         left join api.exercise_taxonomy t on t.kind = 'equipment' and t.key = c.equipment
        where c.is_visible group by 1, 2 order by 3 desc`,
    );
    const muscles = await q<any>(
      `select c.target_muscle as value, t.label_ar, count(*)::int as count
         from api.exercise_catalogue c
         left join api.exercise_taxonomy t on t.kind = 'target' and t.key = c.target_muscle
        where c.is_visible group by 1, 2 order by 3 desc`,
    );
    return { body_parts: bodyParts, equipment, target_muscles: muscles };
  },
});

route({
  method: 'get',
  path: '/api/catalogue/meals',
  tag: 'Catalogue',
  summary: 'Meal library (public meals plus my coach\'s own meals)',
  auth: 'any',
  query: z.object({
    q: z.string().trim().max(80).optional(),
    coach_id: z.string().uuid().optional(),
    page: z.coerce.number().int().min(1).default(1),
    limit: z.coerce.number().int().min(1).max(100).default(20),
  }),
  handler: async ({ query, user }: Ctx) => {
    const { page, limit, offset } = pagination(query);
    const params: unknown[] = [];
    const where: string[] = [];
    // A coach_id in the query is only honoured when it is the caller's own
    // library; otherwise the answer is public meals alone.
    const own = await allowedMealCoachId(user);
    let coachId = query.coach_id ?? null;
    if (coachId && coachId !== own) coachId = null;
    if (!coachId) coachId = own;
    if (coachId) {
      params.push(coachId);
      where.push(`(is_public or coach_id = $${params.length})`);
    } else {
      where.push(`is_public`);
    }
    if (query.q) {
      params.push(`%${query.q}%`);
      where.push(`(name ilike $${params.length} or name_ar ilike $${params.length})`);
    }

    const total = await one<{ count: string }>(
      `select count(*)::text as count from api.meals where ${where.join(' and ')}`,
      params,
    );
    const items = await q<any>(
      `select id, coach_id, name, name_ar, kcal, protein_g, carbs_g, fat_g, photo_url, category
         from api.meals where ${where.join(' and ')} order by name asc limit ${limit} offset ${offset}`,
      params,
    );
    return list(items, Number(total?.count ?? 0), page, limit);
  },
});

route({
  method: 'get',
  path: '/api/catalogue/meals/:id',
  tag: 'Catalogue',
  summary: 'One meal from the library',
  auth: 'any',
  handler: async ({ params, user }: Ctx) => {
    const row = await one<any>(`select * from api.meals where id = $1`, [params.id]);
    // A private meal belongs to the coach who wrote it and the clients he
    // trains; the id alone is not permission to read it.
    if (row && !row.is_public) {
      const own = await allowedMealCoachId(user);
      if (!own || row.coach_id !== own) throw notFound('No meal with that id');
    }
    if (!row) throw notFound('No meal with that id');
    return { meal: row };
  },
});

route({
  method: 'get',
  path: '/api/catalogue/foods',
  tag: 'Catalogue',
  summary: 'Search foods by name or barcode (the meal screens)',
  auth: 'any',
  query: z.object({
    q: z.string().trim().max(80).optional(),
    barcode: z.string().trim().max(40).optional(),
    // One kind of food at a time. The catalogue is thousands of rows and a
    // client that wants the fruit does not want to page through the meat.
    type: z
      .enum(['poultry', 'meat', 'fish', 'eggs', 'dairy', 'carbs', 'vegetables', 'fruits', 'nuts', 'legumes', 'other'])
      .optional(),
    // Which table the row came from. The client app asks for 'egypt' only: his
    // instruction is that the food he sees is Egyptian food, in Arabic, in
    // Egyptian portions, not the USDA seed.
    source: z.string().trim().max(24).optional(),
    page: z.coerce.number().int().min(1).default(1),
    // A page big enough to hold the whole catalogue, so a client can cache it in
    // one go. The cap is the largest page this endpoint serves, not a promise of
    // that many rows.
    limit: z.coerce.number().int().min(1).max(1000).default(20),
  }),
  handler: async ({ query }: Ctx) => {
    const { page, limit, offset } = pagination(query);
    const where: string[] = [];
    const params: unknown[] = [];
    if (query.barcode) {
      params.push(query.barcode);
      where.push(`barcode = $${params.length}`);
    }
    if (query.type) {
      params.push(query.type);
      where.push(`food_type = $${params.length}`);
    }
    if (query.source) {
      params.push(query.source);
      where.push(`source = $${params.length}`);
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
    const total = await one<{ count: string }>(`select count(*)::text as count from api.foods ${clause}`, params);
    const order = `order by ${rank}name`;
    const items = await q<any>(
      `select id, name, name_ar, barcode, kcal, protein_g, carbs_g, fat_g, fibre_g, sugar_g, source, food_type,
              portion_label, portion_grams
         from api.foods ${clause} ${order} limit ${limit} offset ${offset}`,
      params,
    );
    return list(items, Number(total?.count ?? 0), page, limit);
  },
});

route({
  method: 'get',
  path: '/api/catalogue/terms',
  tag: 'Catalogue',
  summary: 'Attribution lines the credits screen shows',
  auth: 'any',
  handler: async () => {
    const items = await q<any>(
      `select source, source_license, count(*)::int as exercises, min(source_attribution) as attribution
         from api.exercise_catalogue
        group by source, source_license order by exercises desc`,
    );
    return { items };
  },
});
/* ------------------------------ favourites ------------------------------ */

route({
  method: 'get',
  path: '/api/client/favourites',
  tag: 'Client',
  summary: 'The exercises I saved',
  auth: 'client',
  handler: async ({ user }: Ctx) => {
    const items = await q<any>(
      `select f.exercise_id, f.created_at, e.name, e.name_ar, e.target_muscle, e.body_part, e.media_path
         from api.favourites f join api.exercise_catalogue e on e.id = f.exercise_id
        where f.user_id = $1 order by f.created_at desc`,
      [user!.id],
    );
    return { items };
  },
});

route({
  method: 'post',
  path: '/api/client/favourites/:exerciseId',
  tag: 'Client',
  summary: 'Save an exercise',
  auth: 'client',
  handler: async ({ params, user }: Ctx) => {
    const exercise = await one<{ id: string }>(
      `select id from api.exercise_catalogue where id = $1`,
      [params.exerciseId],
    );
    if (!exercise) throw notFound('No such exercise');
    await q(
      `insert into api.favourites (user_id, exercise_id) values ($1,$2)
       on conflict (user_id, exercise_id) do nothing`,
      [user!.id, params.exerciseId],
    );
    return { saved: true };
  },
});

route({
  method: 'delete',
  path: '/api/client/favourites/:exerciseId',
  tag: 'Client',
  summary: 'Take an exercise out of my saved list',
  auth: 'client',
  handler: async ({ params, user }: Ctx) => {
    await q(`delete from api.favourites where user_id = $1 and exercise_id = $2`, [
      user!.id,
      params.exerciseId,
    ]);
    return { saved: false };
  },
});
