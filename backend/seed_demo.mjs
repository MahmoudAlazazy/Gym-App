import pg from 'pg';
import fs from 'node:fs';
const env = fs.readFileSync('.env','utf8');
for (const line of env.split('\n')) { const m = line.match(/^([A-Z_]+)=(.*)$/); if (m) process.env[m[1]] = m[2].replace(/^"|"$/g,''); }
const url = new URL(process.env.DATABASE_URL);
url.searchParams.set('sslmode','no-verify');
const client = new pg.Client({ connectionString: url.toString() });
await client.connect();
const q = (s,p) => client.query(s,p);

const CLIENT = '59eba319-3825-438f-82b7-eecec99af56b';
const COACH = '64a91d2f-8368-4f35-a91e-653910d78c7f';
const A = '0ee6b1c3-835e-4de2-a25c-133f25b68edc';
const B = 'a768e3e6-5801-4baa-8a2e-f5dc48205ece';

for (const t of ['workout_logs','workout_assignments','workout_exercises']) {
  const r = await q(`select column_name, is_nullable, column_default from information_schema.columns where table_schema='api' and table_name=$1 order by ordinal_position`,[t]);
  console.log(t, r.rows.map(c=>c.column_name).join(','));
}

// A third session for the coach, so each programme day has its own exercises.
let C = (await q(`select id from api.workouts where coach_id=$1 and title=$2 limit 1`,[COACH,'تمرين قوة وبناء عضل ج'])).rows[0]?.id;
if (!C) {
  C = (await q(`insert into api.workouts (coach_id, title, level, duration_minutes, description) values ($1,$2,'intermediate',40,$3) returning id`,[COACH,'تمرين قوة وبناء عضل ج','جلسة ثالثة: دفع وسحب وأرجل'])).rows[0].id;
  const ex = [['Incline Dumbbell Press',4,'10','chest',0],['Seated Cable Row',3,'12','back',1],['Romanian Deadlift',4,'8','hamstrings',2],['Hanging Leg Raise',3,'15','core',3]];
  for (const [name,sets,reps,muscle,pos] of ex) {
    await q(`insert into api.workout_exercises (workout_id, name, sets, reps, target_muscle, position_index) values ($1,$2,$3,$4,$5,$6)`,[C,name,sets,reps,muscle,pos]);
  }
}
console.log('workoutC', C);

// Programme grid: Mon A, Tue C (today), Thu B - a different session each day.
const pid = 'ffe5dd73-fb21-4860-988c-3ad8a6fda098';
await q(`delete from api.program_days where program_id=$1`,[pid]);
for (let w=1; w<=4; w++) {
  await q(`insert into api.program_days (program_id, week_index, day_of_week, workout_id) values ($1,$2,1,$3),($1,$2,2,$4),($1,$2,4,$5)`,[pid,w,A,C,B]);
}
console.log('grid rows', (await q(`select count(*)::int c from api.program_days where program_id=$1`,[pid])).rows[0].c);

// An assignment for today so the home card and Start are live.
const today = (await q(`select current_date::text d`)).rows[0].d;
console.log('today', today);
const todaysAssignment = (await q(`select id from api.workout_assignments where client_id=$1 and scheduled_for=current_date and workout_id=$2 limit 1`,[CLIENT,C])).rows[0]?.id
  ?? (await q(`insert into api.workout_assignments (workout_id, client_id, coach_id, scheduled_for, status, program_id) values ($1,$2,$3,current_date,'scheduled',$4) returning id`,[C,CLIENT,COACH,pid])).rows[0].id;
console.log('todays assignment', todaysAssignment);

// Completed sessions across the last four days, so the ring and the streak are
// computed from real logged sets rather than typed in.
const days = [3,2,1,0];
for (const back of days) {
  const day = (await q(`select (current_date - $1::int)::text d`,[back])).rows[0].d;
  const workout = back === 0 ? C : (back % 2 === 1 ? A : B);
  let assignment = (await q(`select id from api.workout_assignments where client_id=$1 and scheduled_for=$2 and workout_id=$3 limit 1`,[CLIENT,day,workout])).rows[0]?.id;
  if (!assignment) {
    assignment = (await q(`insert into api.workout_assignments (workout_id, client_id, coach_id, scheduled_for, status, started_at, completed_at, program_id) values ($1,$2,$3,$4,'done',$4::date + time '18:00', $4::date + time '18:45', $5) returning id`,[workout,CLIENT,COACH,day,pid])).rows[0].id;
  } else {
    await q(`update api.workout_assignments set status='done', completed_at=$2::date + time '18:45' where id=$1`,[assignment,day]);
  }
  const exercises = (await q(`select id, sets from api.workout_exercises where workout_id=$1 order by position_index`,[workout])).rows;
  await q(`delete from api.workout_logs where assignment_id=$1`,[assignment]);
  for (const e of exercises) {
    for (let s=1; s<=e.sets; s++) {
      await q(`insert into api.workout_logs (client_id, assignment_id, exercise_id, set_number, reps, weight_kg, rpe, completed_at) values ($1,$2,$3,$4,$5,$6,$7,$8::date + time '18:30')`,
        [CLIENT, assignment, e.id, s, 10, 40, 7, day]);
    }
  }
}
const summary = await q(`select distinct completed_at::date d from api.workout_logs where client_id=$1 order by d desc limit 10`,[CLIENT]);
console.log('log days', summary.rows.map(r=>r.d.toISOString().slice(0,10)).join(' '));
const prof = await q(`select days_per_week from api.goal_profiles where client_id=$1 order by created_at desc limit 1`,[CLIENT]);
console.log('target days', prof.rows[0]);
await client.end();
