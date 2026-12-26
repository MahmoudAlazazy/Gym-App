import fs from 'node:fs';
import pg from 'pg';
import bcrypt from 'bcryptjs';
import { randomUUID } from 'node:crypto';

const url = fs.readFileSync('/tmp/dburl.txt','utf8').trim().replace(/[?&]sslmode=[^&]*/g,'');
const db = new pg.Client({ connectionString: url, ssl: { rejectUnauthorized: false } });
await db.connect();

const PW = fs.readFileSync('/tmp/demo_pw.txt','utf8').trim();
const hash = bcrypt.hashSync(PW, 10);
const ADMIN = '17b38984-2f5d-47df-a793-971f75a3afe2';
const out = {};

const user = async (email, name, role) => {
  const id = randomUUID();
  await db.query(
    `insert into api.users (id,email,password_hash,role,full_name,status,email_verified_at,token_version,failed_login_count)
     values ($1,$2,$3,$4,$5,'active',now(),0,0)`, [id, email, hash, role, name]);
  return id;
};

const coachId = await user('coach.sara@fitclub-demo.test', 'سارة حسن', 'coach');
await db.query(
  `insert into api.coaches (user_id, headline, bio, specialty, city, years_experience, rating, reviews_count, clients_count,
     is_listed, approval_status, approved_at, approved_by, specialities, country)
   values ($1,$2,$3,$4,$5,$6,4.9,37,3,true,'approved',now(),$7,$8,'مصر')`,
  [coachId, 'مدربة قوة وتحويل جسم', 'مدربة معتمدة، 8 سنين خبرة مع مبتدئين وسيدات فوق الأربعين. بتبني البرنامج على قياساتك وتتابعك أسبوعيًا.',
   'تدريب القوة وتحويل الجسم', 'القاهرة، مدينة نصر', 8, ADMIN,
   ['تدريب القوة','خسارة الدهون','تأهيل بعد الإصابة']]);

const plan1 = randomUUID(), plan2 = randomUUID();
await db.query(
  `insert into api.plans (id, coach_id, name, name_ar, description, price_cents, currency, interval_months, sessions_per_month,
     features, features_ar, is_active, sort_order, review_status, audience)
   values ($1,$2,'Monthly coaching','متابعة شهرية',$3,120000,'EGP',1,8,$4,$5,true,0,'approved','coach')`,
  [plan1, coachId, 'برنامج تدريبي شهري مع متابعة أسبوعية وتعديل على حسب تقدمك.',
   ['Training plan updated every week','Weekly check-in call','Chat support','Form check on 2 lifts'],
   ['خطة تدريب بتتحدث كل أسبوع','مكالمة متابعة أسبوعية','دعم على الشات','تصحيح فورم لتمرينين']]);
await db.query(
  `insert into api.plans (id, coach_id, name, name_ar, description, price_cents, currency, interval_months, sessions_per_month,
     features, features_ar, is_active, sort_order, review_status, audience)
   values ($1,$2,'3-month transformation','تحول ٣ شهور',$3,300000,'EGP',3,12,$4,$5,true,1,'approved','coach')`,
  [plan2, coachId, '١٢ أسبوع متابعة كاملة: خطة، تغذية، وقياسات كل أسبوعين.',
   ['12 weeks of programming','Nutrition targets','Measurements every 2 weeks','Priority chat'],
   ['١٢ أسبوع برنامج','أهداف تغذية','قياسات كل أسبوعين','أولوية في الرد']]);

const mkWorkout = async (title, nameAr, level, minutes, exercises) => {
  const id = randomUUID();
  await db.query(
    `insert into api.workouts (id, coach_id, title, name_ar, description, level, duration_minutes, is_template, created_by)
     values ($1,$2,$3,$4,$5,$6,$7,true,$2)`, [id, coachId, title, nameAr, nameAr, level, minutes]);
  let i = 0;
  for (const e of exercises) {
    await db.query(
      `insert into api.workout_exercises (id, workout_id, name, sets, reps, rest_seconds, target_muscle, position_index, target_weight_kg)
       values ($1,$2,$3,$4,$5,$6,$7,$8,$9)`,
      [randomUUID(), id, e[0], e[1], String(e[2]), e[3] ?? 60, e[4] ?? null, i++, e[5] ?? null]);
  }
  return id;
};

const wPush = await mkWorkout('Push day A','يوم الدفع أ','beginner',50,[
  ['Bench press',4,10,90,'صدر',40],['Overhead press',3,10,90,'كتف',25],['Incline dumbbell press',3,12,60,'صدر',16],['Lateral raise',3,15,45,'كتف',8],['Triceps pushdown',3,12,45,'تراي',20]]);
const wPull = await mkWorkout('Pull day A','يوم السحب أ','beginner',50,[
  ['Lat pulldown',4,10,90,'ظهر',40],['Seated cable row',3,12,60,'ظهر',35],['Face pull',3,15,45,'ظهر',15],['Barbell curl',3,12,45,'باي',20]]);
const wLegs = await mkWorkout('Leg day A','يوم الرجل أ','beginner',55,[
  ['Back squat',4,8,120,'رجل',50],['Romanian deadlift',3,10,90,'رجل خلفي',45],['Leg press',3,12,90,'رجل',80],['Standing calf raise',4,15,45,'سمانة',40]]);
const wCardio = await mkWorkout('Cardio + core','كارديو وبطن','beginner',35,[
  ['Treadmill incline walk',1,20,0,'كارديو'],['Plank',3,45,30,'بطن'],['Hanging knee raise',3,12,45,'بطن']]);

const mkClient = async (email, name, goal) => {
  const id = await user(email, name, 'client');
  await db.query(
    `insert into api.goal_profiles (id, client_id, goal, weight_kg, height_cm, age, days_per_week, activity, place, experience_level)
     values ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10)`,
    [randomUUID(), id, goal[0], goal[1], goal[2], goal[3], goal[4], goal[5], 'gym', goal[6]]);
  return id;
};
const c1 = await mkClient('omar.khaled@fitclub-demo.test','عمر خالد',['lose_fat',88.5,178,29,4,'moderate','beginner']);
const c2 = await mkClient('nour.adel@fitclub-demo.test','نور عادل',['build_muscle',61.2,165,26,4,'moderate','intermediate']);
const c3 = await mkClient('youssef.samir@fitclub-demo.test','يوسف سمير',['build_muscle',74.0,175,31,3,'light','beginner']);
const c4 = await mkClient('hana.mostafa@fitclub-demo.test','هنا مصطفى',['lose_fat',70.4,160,34,3,'light','beginner']);

const sub = async (clientId, planId, status, started, end) => {
  const id = randomUUID();
  await db.query(
    `insert into api.subscriptions (id, client_id, coach_id, plan_id, status, started_at, current_period_end, created_at)
     values ($1,$2,$3,$4,$5,$6,$7,$8)`, [id, clientId, coachId, planId, status, started, end, started ?? new Date()]);
  return id;
};
out.sub1 = await sub(c1, plan1, 'active', '2026-12-05T09:00:00Z', '2027-01-05T09:00:00Z');
out.sub2 = await sub(c2, plan2, 'active', '2026-12-10T09:00:00Z', '2027-03-10T09:00:00Z');
out.subPending = await sub(c3, plan1, 'pending', null, null);
out.sub4 = await sub(c4, plan1, 'active', '2026-12-20T09:00:00Z', '2027-01-20T09:00:00Z');

const mkProgram = async (clientId, title, titleAr, days) => {
  const id = randomUUID();
  await db.query(
    `insert into api.training_programs (id, coach_id, client_id, title, title_ar, goal, weeks, notes, is_active)
     values ($1,$2,$3,$4,$5,$6,4,$7,true)`,
    [id, coachId, clientId, title, titleAr, 'build_muscle', 'لو حسيت بأي ألم في الكتف كلمني قبل ما تكمل.']);
  for (let w = 1; w <= 4; w++) {
    for (const d of days) {
      await db.query(
        `insert into api.program_days (id, program_id, week_index, day_of_week, workout_id, label, label_ar)
         values ($1,$2,$3,$4,$5,$6,$7)`, [randomUUID(), id, w, d[0], d[1], d[2], d[3]]);
    }
  }
  return id;
};
const prog1 = await mkProgram(c1, 'Fat loss strength - 4 weeks', 'قوة ونشف - ٤ أسابيع',
  [[2,wPush,'Push','دفع'],[4,wPull,'Pull','سحب'],[6,wLegs,'Legs','رجل'],[7,wCardio,'Cardio','كارديو']]);
const prog2 = await mkProgram(c2, 'Muscle builder - 4 weeks', 'بناء عضل - ٤ أسابيع',
  [[2,wPull,'Pull','سحب'],[3,wLegs,'Legs','رجل'],[5,wPush,'Push','دفع'],[7,wCardio,'Cardio','كارديو']]);
out.prog1 = prog1; out.prog2 = prog2;

const assign = async (clientId, workoutId, date, status, programId) => {
  const id = randomUUID();
  await db.query(
    `insert into api.workout_assignments (id, workout_id, client_id, coach_id, scheduled_for, status, started_at, completed_at, program_id)
     values ($1,$2,$3,$4,$5,$6,$7,$8,$9)`,
    [id, workoutId, clientId, coachId, date, status,
     status === 'done' ? `${date}T16:00:00Z` : null, status === 'done' ? `${date}T17:05:00Z` : null, programId ?? null]);
  return id;
};
const log = async (clientId, assignmentId, workoutId, when, factor) => {
  const { rows } = await db.query(
    `select id, sets, target_weight_kg from api.workout_exercises where workout_id=$1 order by position_index`, [workoutId]);
  for (const ex of rows) {
    const base = Number(ex.target_weight_kg ?? 20) * factor;
    for (let s = 1; s <= Math.min(4, ex.sets); s++) {
      await db.query(
        `insert into api.workout_logs (id, assignment_id, exercise_id, client_id, set_number, reps, weight_kg, rpe, completed_at)
         values ($1,$2,$3,$4,$5,$6,$7,$8,$9)`,
        [randomUUID(), assignmentId, ex.id, clientId, s, 10, (Math.round(base * 2) / 2).toFixed(1), 7 + (s % 3), when]);
    }
  }
};

out.week = [];
for (const [date, w, st] of [['2026-12-22', wPush, 'done'], ['2026-12-24', wPull, 'done'], ['2026-12-26', wLegs, 'scheduled'], ['2026-12-27', wCardio, 'scheduled']]) {
  const a = await assign(c1, w, date, st, prog1);
  if (st === 'done') await log(c1, a, w, `${date}T17:05:00Z`, 1);
  out.week.push(a);
}
for (const [date, w, st] of [['2026-12-22', wPull, 'done'], ['2026-12-23', wLegs, 'done'], ['2026-12-25', wPush, 'scheduled'], ['2026-12-27', wCardio, 'scheduled']]) {
  const a = await assign(c2, w, date, st, prog2);
  if (st === 'done') await log(c2, a, w, `${date}T18:00:00Z`, 1);
  out.week.push(a);
}
for (const [clientId, w, date, f] of [
  [c1, wPush, '2026-12-01', 0.9], [c1, wPull, '2026-12-03', 0.92], [c1, wLegs, '2026-12-05', 0.88],
  [c1, wPush, '2026-12-08', 0.95], [c1, wPull, '2026-12-10', 0.97], [c1, wLegs, '2026-12-12', 0.93],
  [c1, wPush, '2026-12-15', 1.0], [c1, wPull, '2026-12-17', 1.0], [c1, wLegs, '2026-12-19', 0.98],
  [c2, wPull, '2026-12-04', 1.0], [c2, wLegs, '2026-12-06', 0.95], [c2, wPush, '2026-12-11', 1.02],
  [c2, wPull, '2026-12-13', 1.0], [c2, wLegs, '2026-12-18', 1.05],
]) {
  const a = await assign(clientId, w, date, 'done', clientId === c1 ? prog1 : prog2);
  await log(clientId, a, w, `${date}T17:30:00Z`, f);
}

for (const [clientId, rows] of [[c1, [['2026-11-20', 91.4], ['2026-12-05', 89.8], ['2026-12-19', 88.5]]],
                                [c2, [['2026-11-25', 59.8], ['2026-12-10', 60.6], ['2026-12-22', 61.2]]]]) {
  for (const [d, kg] of rows) {
    await db.query(
      `insert into api.goal_profiles (id, client_id, goal, weight_kg, height_cm, age, days_per_week, activity, place, experience_level, created_at)
       select $1,$2,goal,$3,height_cm,age,days_per_week,activity,place,experience_level,$4::timestamptz
         from api.goal_profiles where client_id=$2 order by created_at limit 1`,
      [randomUUID(), clientId, kg, `${d}T08:00:00Z`]);
  }
}

await db.query(
  `insert into api.chat_messages (id, client_id, coach_id, sender_id, body, created_at, read_at)
   values ($1,$2,$3,$4,$5,'2026-12-26T20:10:00Z','2026-12-26T20:20:00Z')`,
  [randomUUID(), c1, coachId, c1, 'السلام عليكم كوتش سارة، خلصت تمرين الرجل النهاردة والوزن زاد 5 كيلو عن الأسبوع اللي فات.']);
await db.query(
  `insert into api.chat_messages (id, client_id, coach_id, sender_id, body, created_at)
   values ($1,$2,$3,$4,$5,'2026-12-26T20:32:00Z')`,
  [randomUUID(), c1, coachId, coachId, 'وعليكم السلام عمر، تمام جدًا. الزيادة دي طبيعية أول أسبوعين، كمّل بنفس الأوزان وخلي الكارديو يوم السبت 25 دقيقة.']);

await db.query(`update api.coaches set clients_count = 3 where user_id = $1`, [coachId]);

console.log(JSON.stringify({ coachId, plan1, plan2, c1, c2, c3, c4, wPush, wPull, wLegs, wCardio, ...out }));
await db.end();
