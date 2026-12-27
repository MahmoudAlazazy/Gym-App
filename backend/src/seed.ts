import crypto from 'crypto';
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
  // A seed that changed is applied again: the files insert only what is
  // missing, so re-running one adds the new rows instead of duplicating the old.
  await pool.query(`alter table api._seeds add column if not exists hash text`);
  const applied = new Map<string, string | null>(
    (await pool.query(`select name, hash from api._seeds`)).rows.map((r: any) => [r.name, r.hash]),
  );
  const files = fs.readdirSync(SEEDS_DIR).filter((f) => f.endsWith('.sql')).sort();
  for (const file of files) {
    const sql = fs.readFileSync(path.join(SEEDS_DIR, file), 'utf8');
    const hash = crypto.createHash('sha256').update(sql).digest('hex');
    if (applied.has(file) && applied.get(file) === hash) {
      console.log(`[seed] ${file} already applied`);
      continue;
    }
    console.log(`[seed] applying ${file} (${Math.round(sql.length / 1024)} KB)`);
    const started = Date.now();
    await pool.query(sql);
    await pool.query(
      `insert into api._seeds (name, hash) values ($1, $2)
       on conflict (name) do update set hash = excluded.hash, applied_at = now()`,
      [file, hash],
    );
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
