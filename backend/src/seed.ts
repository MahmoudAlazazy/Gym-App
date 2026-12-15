import fs from 'fs';
import path from 'path';
import { pool } from './db';

const SEEDS_DIR = path.join(__dirname, '..', 'seeds');

/**
 * Optional data seeds (the exercise catalogue). Kept out of migrations so a
 * deploy boots fast; run it once with `npm run seed`.
 */
async function main(): Promise<void> {
  await pool.query(`create table if not exists api._seeds (name text primary key, applied_at timestamptz not null default now())`);
  const done = new Set((await pool.query(`select name from api._seeds`)).rows.map((r: any) => r.name));
  const files = fs.readdirSync(SEEDS_DIR).filter((f) => f.endsWith('.sql')).sort();
  for (const file of files) {
    if (done.has(file)) {
      console.log(`[seed] ${file} already applied`);
      continue;
    }
    const sql = fs.readFileSync(path.join(SEEDS_DIR, file), 'utf8');
    console.log(`[seed] applying ${file} (${Math.round(sql.length / 1024)} KB)`);
    const started = Date.now();
    await pool.query(sql);
    await pool.query(`insert into api._seeds (name) values ($1)`, [file]);
    console.log(`[seed] ${file} done in ${Math.round((Date.now() - started) / 1000)}s`);
  }
  const count = await pool.query(
    `select (select count(*)::int from api.exercise_catalogue) as exercises,
            (select count(*)::int from api.foods) as foods`,
  );
  console.log(
    `[seed] exercise catalogue rows: ${count.rows[0].exercises}, food catalogue rows: ${count.rows[0].foods}`,
  );
}

main()
  .then(() => process.exit(0))
  .catch((err) => {
    console.error('[seed] failed:', err?.message || err);
    process.exit(1);
  });
