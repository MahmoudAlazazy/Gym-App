import { z } from 'zod';
import { q } from '../db';
import { Ctx, route } from '../http';
import { list, pagination } from '../util';

/**
 * The ready-made programs: the club's own catalogue, not a coach's plan.
 *
 * Reference data, readable by anyone signed in, written by nobody from the app.
 * The two filters narrow one list: level and equipment arrive together and both
 * have to hold, the same way the exercise catalogue's filters do.
 */
const listQuery = z.object({
  q: z.string().trim().max(80).optional(),
  level: z.enum(['beginner', 'intermediate', 'advanced']).optional(),
  equipment: z.enum(['gym', 'dumbbell', 'none']).optional(),
  // The goal a program is for. The four values are the app's own goal words,
  // the same ones the questionnaire stores, and every visible program now
  // carries one.
  goal: z
    .enum(['lose_weight', 'build_muscle', 'get_in_shape', 'general_fitness'])
    .optional(),
  page: z.coerce.number().int().min(1).default(1),
  limit: z.coerce.number().int().min(1).max(100).default(20),
});

route({
  method: 'get',
  path: '/api/programs/catalogue',
  tag: 'Catalogue',
  summary: 'The ready-made programs, filtered by level, equipment and goal',
  auth: 'any',
  query: listQuery,
  cacheTtlMs: 60_000,
  handler: async ({ query }: Ctx) => {
    const { page, limit, offset } = pagination(query);
    const where: string[] = ['is_visible'];
    const params: unknown[] = [];

    if (query.q) {
      params.push(`%${query.q}%`);
      where.push(`(title ilike $${params.length} or split ilike $${params.length})`);
    }
    if (query.level) {
      params.push(query.level);
      where.push(`level = $${params.length}`);
    }
    if (query.equipment) {
      params.push(query.equipment);
      where.push(`equipment = $${params.length}`);
    }
    if (query.goal) {
      params.push(query.goal);
      where.push(`goal = $${params.length}`);
    }
    const clause = where.join(' and ');

    const total = await q<{ count: string }>(
      `select count(*)::text as count from api.program_catalogue where ${clause}`,
      params,
    );
    const items = await q<any>(
      `select id, slug, title, split, level, equipment, routine_count, muscles,
              goal, weeks, sort_order
         from api.program_catalogue
        where ${clause}
        order by sort_order asc
        limit ${limit} offset ${offset}`,
      params,
    );
    return list(items, Number(total[0]?.count ?? 0), page, limit);
  },
});

/**
 * What the filters can offer, with the counts the sheet shows.
 *
 * The two sheets are fixed - three levels, three kinds of kit - so this exists
 * for the counts and for anything that wants to build the list later.
 */
route({
  method: 'get',
  path: '/api/programs/catalogue/meta',
  tag: 'Catalogue',
  summary: 'The values the program filters can take',
  auth: 'any',
  cacheTtlMs: 300_000,
  handler: async () => {
    const levels = await q<any>(
      `select level as value, count(*)::int as count
         from api.program_catalogue
        where is_visible and level is not null
        group by 1 order by 1`,
    );
    const equipment = await q<any>(
      `select equipment as value, count(*)::int as count
         from api.program_catalogue
        where is_visible and equipment is not null
        group by 1 order by 1`,
    );
    const goals = await q<any>(
      `select goal as value, count(*)::int as count
         from api.program_catalogue
        where is_visible and goal is not null
        group by 1 order by 1`,
    );
    const total = await q<{ count: string }>(
      `select count(*)::text as count from api.program_catalogue where is_visible`,
    );
    return { levels, equipment, goals, total: Number(total[0]?.count ?? 0) };
  },
});
