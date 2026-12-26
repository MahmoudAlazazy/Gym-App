import fs from 'fs';
import path from 'path';
import { pool, q } from './db';

const MIGRATIONS_DIR = path.join(__dirname, '..', 'migrations');

export async function runMigrations(): Promise<void> {
  // Two instances booting together must not apply the same file twice. The lock
  // is held for the whole run and released when the connection closes.
  const guard = await pool.connect();
  try {
    await guard.query('select pg_advisory_lock(918273645)');
    await applyAll();
  } finally {
    await guard.query('select pg_advisory_unlock(918273645)').catch(() => undefined);
    guard.release();
  }
}

async function applyAll(): Promise<void> {
  const schema = await pool.query(`select 1 from pg_namespace where nspname = 'api'`);
  if (!schema.rowCount) {
    await pool.query(`create schema api`);
  }
  await pool.query(`create table if not exists api._migrations (name text primary key, applied_at timestamptz not null default now())`);
  const applied = new Set((await q<{ name: string }>(`select name from api._migrations`)).map((r) => r.name));
  const files = fs.readdirSync(MIGRATIONS_DIR).filter((f) => f.endsWith('.sql')).sort();
  for (const file of files) {
    if (applied.has(file)) continue;
    const sql = fs.readFileSync(path.join(MIGRATIONS_DIR, file), 'utf8');
    console.log(`[migrate] applying ${file}`);
    const client = await pool.connect();
    try {
      await client.query('begin');
      await client.query(sql);
      await client.query(`insert into api._migrations (name) values ($1)`, [file]);
      await client.query('commit');
    } catch (err) {
      await client.query('rollback').catch(() => undefined);
      throw err;
    } finally {
      client.release();
    }
  }
  console.log('[migrate] up to date');
}

if (require.main === module) {
  runMigrations()
    .then(() => process.exit(0))
    .catch((err) => {
      console.error('[migrate] failed:', err?.message || err);
      process.exit(1);
    });
}
