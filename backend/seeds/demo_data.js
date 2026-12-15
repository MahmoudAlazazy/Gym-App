// Demo data for a product walkthrough: six coaches, nine clients, their plans,
// subscriptions, workouts, sessions, chat and payments.
//
// Everything it writes carries the @fitclub-demo.test domain or a "(DEMO)" name,
// so a demo row can never be mistaken for a person. It only inserts: nothing is
// deleted or updated outside the rows it owns, and a re-run reuses what is
// already there instead of duplicating a coach's catalogue.
//
//   node seeds/demo_data.js        (with DATABASE_URL in the environment)
//
const { Pool } = require('/tmp/Gym-App/backend/node_modules/pg');
const bcrypt = require('/tmp/Gym-App/backend/node_modules/bcryptjs');

const PASSWORD = 'Demo!2026';
const DOMAIN = 'fitclub-demo.test';

const coaches = [
  { n: 1, name: 'مدرب تجريبي - قوة (DEMO)', specialty: 'strength', headline: 'قوة وبناء عضل', years: 8, prices: [45000, 120000, 200000] },
  { n: 2, name: 'مدرب تجريبي - كارديو (DEMO)', specialty: 'cardio', headline: 'لياقة وكارديو', years: 5, prices: [35000, 95000, 160000] },
  { n: 3, name: 'مدربة تجريبية - يوجا (DEMO)', specialty: 'yoga', headline: 'يوجا ومرونة', years: 6, prices: [40000, 110000, 175000] },
  { n: 4, name: 'مدرب تجريبي - تغذية (DEMO)', specialty: 'nutrition', headline: 'تغذية رياضية', years: 4, prices: [30000, 80000, 140000] },
  { n: 5, name: 'مدرب تجريبي - تأهيل (DEMO)', specialty: 'rehab', headline: 'تأهيل إصابات', years: 9, prices: [50000, 135000, 220000] },
  { n: 6, name: 'مدرب تجريبي - ملاكمة (DEMO)', specialty: 'boxing', headline: 'ملاكمة ولياقة قتالية', years: 7, prices: [42000, 115000, 190000] },
];

const clients = [
  { n: 1, name: 'عميل تجريبي 1 (DEMO)', coach: 1, status: 'active', goal: 'build_muscle' },
  { n: 2, name: 'عميل تجريبي 2 (DEMO)', coach: 1, status: 'active', goal: 'lose_fat' },
  { n: 3, name: 'عميل تجريبي 3 (DEMO)', coach: 2, status: 'active', goal: 'endurance' },
  { n: 4, name: 'عميل تجريبي 4 (DEMO)', coach: 2, status: 'active', goal: 'lose_fat' },
  { n: 5, name: 'عميل تجريبي 5 (DEMO)', coach: 3, status: 'active', goal: 'flexibility' },
  { n: 6, name: 'عميل تجريبي 6 (DEMO)', coach: 4, status: 'active', goal: 'lose_fat' },
  { n: 7, name: 'عميل تجريبي 7 (DEMO)', coach: 5, status: 'pending', goal: 'rehab' },
  { n: 8, name: 'عميل تجريبي 8 (DEMO)', coach: 6, status: 'pending', goal: 'build_muscle' },
  { n: 9, name: 'عميل تجريبي 9 (DEMO)', coach: 3, status: 'expired', goal: 'flexibility' },
];

const photo = (seed) => `https://picsum.photos/seed/${seed}/600/600`;
const VIDEO = 'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerJoyrides.mp4';

(async () => {
  const url = new URL(process.env.DATABASE_URL);
  url.searchParams.set('sslmode', 'no-verify');
  const pool = new Pool({ connectionString: url.toString() });
  const q = (t, p = []) => pool.query(t, p).then((r) => r.rows);
  const hash = await bcrypt.hash(PASSWORD, 10);
  const made = { coaches: [], clients: [], plans: 0, subscriptions: [], workouts: 0, assignments: 0, logs: 0, sessions: 0, messages: 0, meals: 0, payments: 0 };

  const upsertUser = async (email, role, name, avatar) => {
    const existing = await q(`select id from api.users where email = $1`, [email]);
    if (existing.length) return existing[0].id;
    const [row] = await q(
      `insert into api.users (email, password_hash, role, full_name, avatar_url, email_verified_at, status)
       values ($1,$2,$3,$4,$5,now(),'active') returning id`,
      [email, hash, role, name, avatar],
    );
    return row.id;
  };

  const coachIds = {};
  for (const c of coaches) {
    const email = `demo.coach${c.n}@${DOMAIN}`;
    const coachId = await upsertUser(email, 'coach', c.name, photo(`demo-coach-${c.n}`));
    coachIds[c.n] = coachId;
    await q(
      `insert into api.coaches (user_id, headline, bio, specialty, city, years_experience, rating, reviews_count, clients_count, cover_url, is_listed, approval_status, approved_at)
       values ($1,$2,$3,$4,'Sohag',$5,$6,$7,0,$8,true,'approved',now())
       on conflict (user_id) do update set headline = excluded.headline, cover_url = excluded.cover_url, approval_status = 'approved', is_listed = true`,
      [coachId, c.headline, `${c.headline}. حساب تجريبي لعرض التطبيق.`, c.specialty, c.years, 4.5 + (c.n % 5) / 10, 10 + c.n * 7, photo(`demo-cover-${c.n}`)],
    );
    const tiers = [
      { name: 'شهري (DEMO)', months: 1, price: c.prices[0], sessions: 4, order: 1 },
      { name: '٣ شهور (DEMO)', months: 3, price: c.prices[1], sessions: 12, order: 2 },
      { name: 'بريميوم (DEMO)', months: 6, price: c.prices[2], sessions: 30, order: 3 },
    ];
    const havePlans = (await q(`select count(*)::int c from api.plans where coach_id = $1`, [coachId]))[0].c;
    for (const t of tiers) {
      if (havePlans > 0) {
        const row = await q(`select id from api.plans where coach_id = $1 and name = $2`, [coachId, t.name]);
        if (row.length) { made[`plan_${c.n}_${t.months}`] = row[0].id; continue; }
      }
      const [p] = await q(
        `insert into api.plans (coach_id, name, description, price_cents, currency, interval_months, sessions_per_month, features, is_active, sort_order)
         values ($1,$2,$3,$4,'EGP',$5,$6,$7,true,$8) returning id`,
        [coachId, t.name, `${t.name} مع ${c.name}`, t.price, t.months, t.sessions, [`${t.sessions} حصة`, 'متابعة أسبوعية', 'خطة تغذية'], t.order],
      );
      made.plans += 1;
      made[`plan_${c.n}_${t.months}`] = p.id;
    }
    // two workouts with exercises
    for (const w of [{ title: `تمرين ${c.headline} أ (DEMO)`, level: 'beginner' }, { title: `تمرين ${c.headline} ب (DEMO)`, level: 'intermediate' }]) {
      const already = await q(`select id from api.workouts where coach_id = $1 and title = $2`, [coachId, w.title]);
      if (already.length) { made[`workout_${c.n}_${w.level}`] = already[0].id; continue; }
      const [wk] = await q(
        `insert into api.workouts (coach_id, title, description, level, duration_minutes, is_template)
         values ($1,$2,$3,$4,45,true) returning id`,
        [coachId, w.title, 'قالب تجريبي', w.level],
      );
      made.workouts += 1;
      made[`workout_${c.n}_${w.level}`] = wk.id;
      const ex = [['Barbell Bench Press', 4, '10'], ['Lat Pulldown', 3, '12'], ['Squat', 4, '8'], ['Plank', 3, '60s']];
      for (let i = 0; i < ex.length; i++) {
        await q(
          `insert into api.workout_exercises (workout_id, name, sets, reps, rest_seconds, target_muscle, position_index)
           values ($1,$2,$3,$4,60,$5,$6)`,
          [wk.id, ex[i][0], ex[i][1], ex[i][2], 'full body', i],
        );
      }
    }
    // three meals in the library
    const mealRows = [
      ['فراخ مشوية (DEMO)', 'Grilled chicken', 420, 45, 10, 12],
      ['أرز بني (DEMO)', 'Brown rice', 320, 8, 60, 5],
      ['سلطة بروتين (DEMO)', 'Protein salad', 260, 22, 18, 9],
    ];
    const haveMeals = (await q(`select count(*)::int c from api.meals where coach_id = $1`, [coachId]))[0].c;
    for (const m of mealRows) {
      if (haveMeals > 0) break;
      await q(
        `insert into api.meals (coach_id, name, name_ar, kcal, protein_g, carbs_g, fat_g, photo_url, category, is_public)
         values ($1,$2,$3,$4,$5,$6,$7,$8,'meal',true)`,
        [coachId, m[1], m[0], m[2], m[3], m[4], m[5], photo(`demo-meal-${c.n}-${m[1]}`)],
      );
      made.meals += 1;
    }
    made.coaches.push({ email, name: c.name });
  }

  const clientIds = {};
  for (const cl of clients) {
    const email = `demo.client${cl.n}@${DOMAIN}`;
    const clientId = await upsertUser(email, 'client', cl.name, photo(`demo-client-${cl.n}`));
    clientIds[cl.n] = clientId;
    await q(
      `insert into api.goal_profiles (client_id, goal, weight_kg, height_cm, age, days_per_week, place, experience_level, injuries, notes)
       values ($1,$2,$3,$4,$5,$6,'gym',$7,$8,'حساب تجريبي')`,
      [clientId, cl.goal, 70 + cl.n, 170 + (cl.n % 10), 22 + (cl.n % 12), 3 + (cl.n % 3), cl.n % 2 ? 'beginner' : 'intermediate', []],
    );
    const coachId = coachIds[cl.coach];
    const planId = made[`plan_${cl.coach}_${cl.status === 'active' ? 3 : 1}`];
    const started = cl.status === 'expired' ? 'now() - interval \'200 days\'' : 'now() - interval \'20 days\'';
    const ends = cl.status === 'expired' ? 'now() - interval \'20 days\'' : 'now() + interval \'70 days\'';
    const [sub] = await q(
      `insert into api.subscriptions (client_id, coach_id, plan_id, status, started_at, current_period_end, receipt_url, created_at)
       values ($1,$2,$3,$4,${started},${ends},$5,now()) returning id`,
      [clientId, coachId, planId, cl.status, cl.status === 'pending' ? photo(`demo-receipt-${cl.n}`) : null],
    );
    made.subscriptions.push({ email, status: cl.status, coach: cl.coach, subscription_id: sub.id });
    if (cl.status === 'active') {
      const plan = await q(`select price_cents, currency from api.plans where id = $1`, [planId]);
      await q(
        `insert into api.payments (subscription_id, client_id, coach_id, amount_cents, currency, status, method)
         values ($1,$2,$3,$4,$5,'paid','transfer')`,
        [sub.id, clientId, coachId, plan[0].price_cents, plan[0].currency],
      );
      made.payments += 1;
      // assignments: two done with logs, one scheduled
      for (let k = 0; k < 3; k++) {
        const workoutId = made[`workout_${cl.coach}_${k === 0 ? 'beginner' : 'intermediate'}`];
        const status = k < 2 ? 'done' : 'scheduled';
        const dayOffset = k === 0 ? -7 : k === 1 ? -3 : 2;
        const [a] = await q(
          `insert into api.workout_assignments (workout_id, client_id, coach_id, scheduled_for, status, completed_at)
           values ($1,$2,$3,(current_date + $4::int),$5,${status === 'done' ? 'now()' : 'null'}) returning id`,
          [workoutId, clientId, coachId, dayOffset, status],
        );
        made.assignments += 1;
        if (status === 'done') {
          const ex = await q(`select id from api.workout_exercises where workout_id = $1 order by position_index limit 2`, [workoutId]);
          for (const e of ex) {
            for (let s = 1; s <= 2; s++) {
              await q(
                `insert into api.workout_logs (assignment_id, exercise_id, client_id, set_number, reps, weight_kg, completed_at)
                 values ($1,$2,$3,$4,$5,$6,now() - interval '${k === 0 ? 7 : 3} days')`,
                [a.id, e.id, clientId, s, 10, 20 + cl.n * 2],
              );
              made.logs += 1;
            }
          }
        }
      }
      // sessions: one today, two upcoming
      const sessions = [
        { title: 'حصة تجريبية اليوم (DEMO)', start: 'current_date + interval \'18 hours\'', end: 'current_date + interval \'19 hours\'', status: 'scheduled' },
        { title: 'حصة تجريبية قادمة (DEMO)', start: 'current_date + interval \'3 days\'', end: 'current_date + interval \'3 days 1 hour\'', status: 'scheduled' },
      ];
      for (const s of sessions) {
        await q(
          `insert into api.sessions (client_id, coach_id, title, starts_at, ends_at, location, status)
           values ($1,$2,$3,${s.start},${s.end},'الجيم',$4)`,
          [clientId, coachId, s.title, s.status],
        );
        made.sessions += 1;
      }
      // chat: client asks, coach answers, one meal photo, one workout video
      const thread = [
        { from: 'client', body: 'مساء الخير يا كوتش، النهاردة التمرين كان صعب شوية (DEMO)' },
        { from: 'coach', body: 'تمام يا بطل، قلل الوزن ١٠٪ المرة الجاية (DEMO)' },
        { from: 'client', body: 'أكلة الغدا النهاردة (DEMO)', url: photo(`demo-chat-meal-${cl.n}`), type: 'image' },
        { from: 'coach', body: 'طريقة أداء السكوات (DEMO)', url: VIDEO, type: 'video' },
      ];
      for (let i = 0; i < thread.length; i++) {
        const t = thread[i];
        await q(
          `insert into api.chat_messages (client_id, coach_id, sender_id, body, attachment_url, attachment_type, read_at, created_at)
           values ($1,$2,$3,$4,$5,$6,${i < 2 ? 'now()' : 'null'}, now() - interval '${thread.length - i} hours')`,
          [clientId, coachId, t.from === 'client' ? clientId : coachId, t.body, t.url ?? null, t.type ?? null],
        );
        made.messages += 1;
      }
    }
    made.clients.push({ email, name: cl.name, coach: cl.coach, subscription: cl.status });
  }

  console.log(JSON.stringify(made, null, 2));
  await pool.end();
})().catch((e) => { console.error('SEED FAILED:', e.message); process.exit(1); });
