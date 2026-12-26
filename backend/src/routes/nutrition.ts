import { z } from 'zod';
import { one, q, pool } from '../db';
import { badRequest, notFound, today } from '../util';
import { Ctx, route } from '../http';
import { notify } from '../notify';
import { assertCoachOwnsClient, myCoachId } from '../domain';

const uuid = z.string().uuid();

/**
 * A nutrition plan is the coach's: he builds it out of the food catalogue and
 * sends it to one client. Both apps read the same rows: the coach's editor and
 * the client's day come from these three tables, and the numbers on an item are
 * worked out once, when the coach saves, from the catalogue food's per-100 g
 * values scaled to the amount he set.
 */
const itemInput = z.object({
  food_id: uuid.optional(),
  name: z.string().trim().min(1).max(140).optional(),
  amount_g: z.coerce.number().min(1).max(5000),
});

const mealInput = z.object({
  name: z.string().trim().min(1).max(60),
  note: z.string().trim().max(1000).optional(),
  items: z.array(itemInput).max(60).default([]),
});

const planInput = z.object({
  title: z.string().trim().min(2).max(120).optional(),
  note: z.string().trim().max(2000).optional(),
  meals: z.array(mealInput).max(12),
});

type Item = { food_id?: string; name?: string; amount_g: number };

/** The food's own per-100 g numbers, scaled to the amount, rounded like the catalogue. */
async function resolveItems(items: Item[]) {
  const ids = [...new Set(items.map((i) => i.food_id).filter(Boolean) as string[])];
  const foods = ids.length
    ? await q<any>(
        `select id, name, name_ar, kcal, protein_g, carbs_g, fat_g, fibre_g, sugar_g
           from api.foods where id = any($1::uuid[])`,
        [ids],
      )
    : [];
  const byId = new Map(foods.map((f) => [f.id, f]));
  return items.map((item) => {
    if (item.food_id) {
      const food = byId.get(item.food_id);
      if (!food) throw badRequest('One of those foods is not in the catalogue.', 'unknown_food');
      const scale = (value: unknown) => {
        const n = Number(value);
        return Number.isFinite(n) ? Math.round(n * (item.amount_g / 100) * 10) / 10 : null;
      };
      return {
        food_id: food.id,
        name: food.name,
        name_ar: food.name_ar,
        amount_g: item.amount_g,
        kcal: scale(food.kcal),
        protein_g: scale(food.protein_g),
        carbs_g: scale(food.carbs_g),
        fat_g: scale(food.fat_g),
        fibre_g: scale(food.fibre_g),
        sugar_g: scale(food.sugar_g),
      };
    }
    // A food the coach typed himself still needs its name; it carries no
    // catalogue numbers, and the plan shows that rather than a made-up zero.
    if (!item.name) throw badRequest('A food needs a catalogue id or a name.', 'item_needs_name');
    return {
      food_id: null,
      name: item.name,
      name_ar: null,
      amount_g: item.amount_g,
      kcal: null,
      protein_g: null,
      carbs_g: null,
      fat_g: null,
      fibre_g: null,
      sugar_g: null,
    };
  });
}

/** One plan with its meals, their foods, and the day's totals. */
async function planTree(planId: string, clientId?: string) {
  const plan = await one<any>(
    `select p.*, c.full_name as client_name, co.full_name as coach_name
       from api.nutrition_plans p
       join api.users c on c.id = p.client_id
       join api.users co on co.id = p.coach_id
      where p.id = $1`,
    [planId],
  );
  if (!plan) return null;
  const meals = await q<any>(
    `select * from api.nutrition_plan_meals where plan_id = $1 order by position, created_at`,
    [planId],
  );
  const items = await q<any>(
    `select i.* from api.nutrition_plan_items i
       join api.nutrition_plan_meals m on m.id = i.meal_id
      where m.plan_id = $1 and i.replaced_at is null
      order by i.position, i.created_at`,
    [planId],
  );
  const eaten = clientId
    ? await q<any>(
        `select meal_id from api.nutrition_plan_meal_logs
          where client_id = $1 and eaten_on = (now() at time zone 'Africa/Cairo')::date
            and meal_id = any($2::uuid[])`,
        [clientId, meals.map((m) => m.id)],
      )
    : [];
  const eatenSet = new Set(eaten.map((e) => e.meal_id));
  const byMeal = new Map<string, any[]>();
  for (const item of items) {
    const list = byMeal.get(item.meal_id) ?? [];
    list.push(item);
    byMeal.set(item.meal_id, list);
  }
  const shaped = meals.map((meal) => {
    const own = byMeal.get(meal.id) ?? [];
    const sum = (key: string) =>
      Math.round(own.reduce((total, i) => total + (Number(i[key]) || 0), 0) * 10) / 10;
    return {
      ...meal,
      items: own,
      eaten_today: eatenSet.has(meal.id),
      totals: {
        kcal: sum('kcal'),
        protein_g: sum('protein_g'),
        carbs_g: sum('carbs_g'),
        fat_g: sum('fat_g'),
        fibre_g: sum('fibre_g'),
        sugar_g: sum('sugar_g'),
      },
    };
  });
  const day = shaped.reduce(
    (acc: Record<string, number>, meal: { totals: Record<string, number> }) => {
      for (const key of Object.keys(acc)) acc[key] = Math.round((acc[key] + meal.totals[key]) * 10) / 10;
      return acc;
    },
    { kcal: 0, protein_g: 0, carbs_g: 0, fat_g: 0, fibre_g: 0, sugar_g: 0 },
  );
  return { plan, meals: shaped, totals: day };
}

// ---------------------------------------------------------------- coach side

route({
  method: 'get',
  path: '/api/coach/nutrition-plans',
  tag: 'Coach',
  summary: 'The nutrition plans I built, newest first',
  auth: 'coach-approved',
  query: z.object({ client_id: uuid.optional() }),
  handler: async ({ query, user }: Ctx) => {
    const where = [`p.coach_id = $1`];
    const params: unknown[] = [user!.id];
    if (query.client_id) {
      params.push(query.client_id);
      where.push(`p.client_id = $${params.length}`);
    }
    const items = await q<any>(
      `select p.id, p.client_id, p.title, p.status, p.sent_at, p.created_at, p.updated_at,
              u.full_name as client_name,
              (select count(*)::int from api.nutrition_plan_meals m where m.plan_id = p.id) as meal_count,
              (select coalesce(sum(i.kcal),0)::float from api.nutrition_plan_items i
                 join api.nutrition_plan_meals m on m.id = i.meal_id where m.plan_id = p.id) as kcal
         from api.nutrition_plans p join api.users u on u.id = p.client_id
        where ${where.join(' and ')} order by p.updated_at desc limit 50`,
      params,
    );
    return { items };
  },
});

route({
  method: 'post',
  path: '/api/coach/nutrition-plans',
  tag: 'Coach',
  summary: 'Start a nutrition plan for one of my clients',
  auth: 'coach-approved',
  body: z.object({
    client_id: uuid,
    title: z.string().trim().min(2).max(120),
    note: z.string().trim().max(2000).optional(),
  }),
  handler: async ({ body, user }: Ctx) => {
    await assertCoachOwnsClient(user!.id, body.client_id);
    const row = await one<any>(
      `insert into api.nutrition_plans (coach_id, client_id, title, note)
       values ($1,$2,$3,$4) returning *`,
      [user!.id, body.client_id, body.title, body.note ?? null],
    );
    return { plan: row };
  },
});

route({
  method: 'get',
  path: '/api/coach/nutrition-plans/:id',
  tag: 'Coach',
  summary: 'One plan with its meals, foods and totals',
  auth: 'coach-approved',
  handler: async ({ params, user }: Ctx) => {
    const owned = await one<any>(`select id from api.nutrition_plans where id = $1 and coach_id = $2`, [
      params.id,
      user!.id,
    ]);
    if (!owned) throw notFound('No plan with that id');
    const tree = await planTree(params.id);
    if (!tree) throw notFound('No plan with that id');
    return tree;
  },
});

route({
  method: 'put',
  path: '/api/coach/nutrition-plans/:id',
  tag: 'Coach',
  summary: 'Save the whole plan: its meals, the foods in them and the amounts',
  description:
    'The body is the plan as the editor holds it, so the server replaces the meals and foods of that plan in one transaction and works out every item\'s numbers from the catalogue. Sending is a separate call.',
  auth: 'coach-approved',
  body: planInput,
  handler: async ({ params, body, user }: Ctx) => {
    const plan = await one<any>(`select * from api.nutrition_plans where id = $1 and coach_id = $2`, [
      params.id,
      user!.id,
    ]);
    if (!plan) throw notFound('No plan with that id');
    const input = body as {
      title?: string;
      note?: string;
      meals: { name: string; note?: string; items: Item[] }[];
    };
    const resolved = await Promise.all(input.meals.map((meal) => resolveItems(meal.items)));

    const client = await pool.connect();
    try {
      await client.query('begin');
      await client.query(`delete from api.nutrition_plan_meals where plan_id = $1`, [params.id]);
      for (let m = 0; m < input.meals.length; m++) {
        const meal = input.meals[m];
        const saved = await client.query(
          `insert into api.nutrition_plan_meals (plan_id, name, note, position) values ($1,$2,$3,$4) returning id`,
          [params.id, meal.name, meal.note ?? null, m],
        );
        const mealId = saved.rows[0].id as string;
        for (let i = 0; i < resolved[m].length; i++) {
          const item = resolved[m][i];
          await client.query(
            `insert into api.nutrition_plan_items
               (meal_id, food_id, name, name_ar, amount_g, kcal, protein_g, carbs_g, fat_g, fibre_g, sugar_g, position)
             values ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12)`,
            [
              mealId,
              item.food_id,
              item.name,
              item.name_ar,
              item.amount_g,
              item.kcal,
              item.protein_g,
              item.carbs_g,
              item.fat_g,
              item.fibre_g,
              item.sugar_g,
              i,
            ],
          );
        }
      }
      await client.query(
        `update api.nutrition_plans
            set title = coalesce($2, title), note = coalesce($3, note), updated_at = now()
          where id = $1`,
        [params.id, input.title ?? null, input.note ?? null],
      );
      await client.query('commit');
    } catch (err) {
      await client.query('rollback').catch(() => undefined);
      throw err;
    } finally {
      client.release();
    }
    const tree = await planTree(params.id);
    if (!tree) throw notFound('No plan with that id');
    return tree;
  },
});

route({
  method: 'post',
  path: '/api/coach/nutrition-plans/:id/send',
  tag: 'Coach',
  summary: 'Send the plan to the client (or send it again after an edit)',
  auth: 'coach-approved',
  handler: async ({ params, user }: Ctx) => {
    const plan = await one<any>(`select * from api.nutrition_plans where id = $1 and coach_id = $2`, [
      params.id,
      user!.id,
    ]);
    if (!plan) throw notFound('No plan with that id');
    const meals = await one<{ count: string }>(
      `select count(*)::text as count from api.nutrition_plan_meals where plan_id = $1`,
      [params.id],
    );
    if (!meals || meals.count === '0') throw badRequest('A plan with no meals has nothing to send.', 'empty_plan');
    const row = await one<any>(
      `update api.nutrition_plans set status = 'sent', sent_at = now(), updated_at = now()
        where id = $1 returning *`,
      [params.id],
    );
    await notify({
      userId: row.client_id,
      kind: 'plan.sent',
      title: 'خطة أكل جديدة من مدربك',
      body: row.title ?? null,
      data: { plan_id: row.id },
    });
    return { plan: row };
  },
});

// --------------------------------------------------------------- client side

/** The plan is his to eat, so a swap marks it as his own change and says when. */
async function markClientEdited(planId: string) {
  await q(`update api.nutrition_plans set client_edited_at = now() where id = $1`, [planId]);
}

/** One row of the food catalogue, with the numbers scaled to the amount. */
async function swappedItem(foodId: string, amountG: number) {
  const [item] = await resolveItems([{ food_id: foodId, amount_g: amountG }]);
  return item;
}

route({
  method: 'get',
  path: '/api/client/nutrition-plan',
  tag: 'Client',
  summary: 'The nutrition plan my coach sent me, meal by meal, with today\'s ticks',
  auth: 'client',
  handler: async ({ user }: Ctx) => {
    // Which of the two meal screens he gets is the server's answer, not the
    // app's guess: a client with a coach follows the plan he was sent, and a
    // client without one searches the food catalogue.
    const coachId = await myCoachId(user!.id);
    const hasCoach = coachId != null;
    const plan = await one<any>(
      `select id from api.nutrition_plans
        where client_id = $1 and status = 'sent' order by sent_at desc nulls last limit 1`,
      [user!.id],
    );
    if (!plan) return { plan: null, meals: [], totals: null, has_coach: hasCoach, has_plan: false };
    const tree = await planTree(plan.id, user!.id);
    return tree
      ? { ...tree, has_coach: hasCoach, has_plan: true }
      : { plan: null, meals: [], totals: null, has_coach: hasCoach, has_plan: false };
  },
});

route({
  method: 'put',
  path: '/api/client/nutrition-plan/items/:itemId',
  tag: 'Client',
  summary: 'Swap one item of my plan for a catalogue food at a weight I choose',
  auth: 'client',
  params: z.object({ itemId: uuid }),
  body: z.object({ food_id: uuid, amount_g: z.coerce.number().min(1).max(5000) }),
  handler: async ({ params, body, user }: Ctx) => {
    // Ownership is the join, not the id: an item on somebody else's plan is
    // not found here, the same answer as an id that does not exist.
    const row = await one<any>(
      `select i.id, p.id as plan_id
         from api.nutrition_plan_items i
         join api.nutrition_plan_meals m on m.id = i.meal_id
         join api.nutrition_plans p on p.id = m.plan_id
        where i.id = $1 and p.client_id = $2`,
      [params.itemId, user!.id],
    );
    if (!row) throw notFound('That item is not on your plan.');
    const item = await swappedItem(body.food_id, body.amount_g);
    await q(
      `update api.nutrition_plan_items
          set food_id = $2, name = $3, name_ar = $4, amount_g = $5,
              kcal = $6, protein_g = $7, carbs_g = $8, fat_g = $9,
              fibre_g = $10, sugar_g = $11
        where id = $1`,
      [row.id, item.food_id, item.name, item.name_ar, item.amount_g, item.kcal,
       item.protein_g, item.carbs_g, item.fat_g, item.fibre_g, item.sugar_g],
    );
    await markClientEdited(row.plan_id);
    return planTree(row.plan_id, user!.id);
  },
});

route({
  method: 'put',
  path: '/api/client/nutrition-plan/meals/:mealId',
  tag: 'Client',
  summary: 'Swap a whole meal of my plan for one catalogue food at a weight I choose',
  auth: 'client',
  params: z.object({ mealId: uuid }),
  body: z.object({ food_id: uuid, amount_g: z.coerce.number().min(1).max(5000) }),
  handler: async ({ params, body, user }: Ctx) => {
    const row = await one<any>(
      `select m.id, p.id as plan_id
         from api.nutrition_plan_meals m
         join api.nutrition_plans p on p.id = m.plan_id
        where m.id = $1 and p.client_id = $2`,
      [params.mealId, user!.id],
    );
    if (!row) throw notFound('That meal is not on your plan.');
    const item = await swappedItem(body.food_id, body.amount_g);
    // The coach's own items are set aside, not deleted: the row keeps what he
    // wrote, and the plan the client reads is the one without them.
    await q(
      `update api.nutrition_plan_items set replaced_at = now()
        where meal_id = $1 and replaced_at is null`,
      [row.id],
    );
    await q(
      `insert into api.nutrition_plan_items
         (meal_id, food_id, name, name_ar, amount_g, kcal, protein_g, carbs_g, fat_g, fibre_g, sugar_g, position)
       values ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,0)`,
      [row.id, item.food_id, item.name, item.name_ar, item.amount_g, item.kcal,
       item.protein_g, item.carbs_g, item.fat_g, item.fibre_g, item.sugar_g],
    );
    await markClientEdited(row.plan_id);
    return planTree(row.plan_id, user!.id);
  },
});

route({
  method: 'post',
  path: '/api/client/nutrition-plan/meals/:mealId/eaten',
  tag: 'Client',
  summary: 'Mark one meal of the plan as eaten today',
  auth: 'client',
  body: z.object({ eaten_on: z.string().regex(/^\d{4}-\d{2}-\d{2}$/).optional() }),
  handler: async ({ params, body, user }: Ctx) => {
    const meal = await one<any>(
      `select m.id from api.nutrition_plan_meals m
         join api.nutrition_plans p on p.id = m.plan_id
        where m.id = $1 and p.client_id = $2 and p.status = 'sent'`,
      [params.mealId, user!.id],
    );
    if (!meal) throw notFound('No such meal on your plan');
    await q(
      `insert into api.nutrition_plan_meal_logs (meal_id, client_id, eaten_on)
       values ($1,$2,$3) on conflict (meal_id, client_id, eaten_on) do nothing`,
      [params.mealId, user!.id, body.eaten_on ?? today()],
    );
    return { eaten: true, eaten_on: body.eaten_on ?? today() };
  },
});

route({
  method: 'delete',
  path: '/api/client/nutrition-plan/meals/:mealId/eaten',
  tag: 'Client',
  summary: 'Take the tick back off a meal I marked eaten today',
  auth: 'client',
  handler: async ({ params, user }: Ctx) => {
    const meal = await one<any>(
      `select m.id from api.nutrition_plan_meals m
         join api.nutrition_plans p on p.id = m.plan_id
        where m.id = $1 and p.client_id = $2`,
      [params.mealId, user!.id],
    );
    if (!meal) throw notFound('No such meal on your plan');
    await q(`delete from api.nutrition_plan_meal_logs where meal_id = $1 and client_id = $2 and eaten_on = (now() at time zone 'Africa/Cairo')::date`, [
      params.mealId,
      user!.id,
    ]);
    return { eaten: false };
  },
});
