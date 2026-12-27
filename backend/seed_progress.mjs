// Seed three completed sessions for Mahmoud's own client account so the
// Progress screen can be captured with real rows in it. Insert only, no
// deletes, and every id it writes is printed.
import 'dotenv/config';
import pg from 'pg';
import { randomUUID } from 'node:crypto';

const url = (process.env.DATABASE_URL || '').replace(/[?&]sslmode=[^&]*/g, '');
const db = new pg.Client({ connectionString: url, ssl: { rejectUnauthorized: false } });
await db.connect();

const CLIENT = '2f301048-81c5-469c-ade4-7f20fbedc680';
const COACH = '64a91d2f-8368-4f35-a91e-653910d78c7f';
const PUSH = '54f12f6d-5878-4c36-bc32-f23c92cfd7a0';
const STRENGTH = '6cb025ac-33e7-46fa-8e85-bbecea56cab1';

const exercises = async (workoutId) => {
  const { rows } = await db.query(
    `select id, name, sets, reps, target_weight_kg from api.workout_exercises
      where workout_id = $1 order by position_index`,
    [workoutId],
  );
  return rows;
};

const repsOf = (raw, fallback) => {
  if (raw == null) return fallback;
  const m = String(raw).match(/\d+/);
  return m ? Number(m[0]) : fallback;
};

// Days back from today, at a plausible evening hour, in the user's timezone.
const at = (daysAgo, hour, minute) => {
  const d = new Date();
  d.setDate(d.getDate() - daysAgo);
  d.setHours(hour, minute, 0, 0);
  return d;
};

const plan = [
  { workout: PUSH, daysAgo: 1, hour: 18, minute: 30, bump: 0 },
  { workout: STRENGTH, daysAgo: 3, hour: 19, minute: 10, bump: 2.5 },
  { workout: PUSH, daysAgo: 5, hour: 18, minute: 5, bump: 0 },
];

const written = [];

for (const session of plan) {
  const when = at(session.daysAgo, session.hour, session.minute);
  const assignmentId = randomUUID();
  await db.query(
    `insert into api.workout_assignments
       (id, workout_id, client_id, coach_id, scheduled_for, status, started_at, completed_at, created_at)
     values ($1,$2,$3,$4,$5,'done',$6,$6,$7)`,
    [assignmentId, session.workout, CLIENT, COACH, when, when, when],
  );

  const rows = await exercises(session.workout);
  let logs = 0;
  let minute = 0;
  for (const ex of rows) {
    const sets = Number(ex.sets ?? 3) || 3;
    const reps = repsOf(ex.reps, 10);
    const weight = Number(ex.target_weight_kg ?? 0) || 20;
    for (let s = 1; s <= sets; s++) {
      const loggedAt = new Date(when.getTime() + minute * 60000);
      minute += 4;
      await db.query(
        `insert into api.workout_logs
           (id, assignment_id, client_id, set_number, reps, weight_kg, completed_at)
         values ($1,$2,$3,$4,$5,$6,$7)`,
        [randomUUID(), assignmentId, CLIENT, s, reps, weight + session.bump, loggedAt],
      );
      logs++;
    }
  }
  written.push({ assignment: assignmentId, workout: session.workout, at: when.toISOString(), sets: logs });
}

console.log(JSON.stringify(written, null, 2));

const check = await db.query(
  `select date_trunc('day', completed_at)::date as day, count(*)::int as sets,
          coalesce(sum(coalesce(weight_kg,0)*coalesce(reps,0)),0)::float as volume
     from api.workout_logs where client_id = $1 group by 1 order by 1 desc`,
  [CLIENT],
);
console.log('logs by day', JSON.stringify(check.rows));

await db.end();
