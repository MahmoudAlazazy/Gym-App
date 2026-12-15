import 'dotenv/config';
import pg from 'pg';
const { Pool } = pg;
const url = process.env.DATABASE_URL.replace(/sslmode=(require|prefer|verify-ca)/g, 'sslmode=no-verify');
const pool = new Pool({ connectionString: url, ssl: { rejectUnauthorized: false } });
(async () => {
  const r = await pool.query(
    `select a.id as assignment, u.email, w.title,
            count(*) filter (where we.catalogue_id is not null) as cat_rows,
            count(*) as rows
       from api.workout_assignments a
       join api.workouts w on w.id = a.workout_id
       join api.users u on u.id = a.client_id
       join api.workout_exercises we on we.workout_id = w.id
      group by 1,2,3
     having count(*) filter (where we.catalogue_id is not null) > 0
      order by cat_rows desc limit 12`,
  );
  console.table(r.rows);
  await pool.end();
})().catch((e) => {
  console.error('ERR', e.message);
  process.exit(1);
});
