import { Pool, PoolClient, QueryResultRow } from 'pg';
import { env } from './env';

/** pg 8.16+ treats sslmode=require as verify-full; Supabase's pooler uses a
 *  chain Node does not trust out of the box, so relax it to no-verify and keep
 *  the explicit ssl option below. */
function normalizeUrl(url: string): string {
  return url.replace(/sslmode=(require|prefer|verify-ca)/g, 'sslmode=no-verify');
}

export const pool = new Pool({
  connectionString: normalizeUrl(env.databaseUrl),
  ssl: env.databaseSsl ? { rejectUnauthorized: false } : undefined,
  max: Number(process.env.PGPOOL_MAX || 6),
  idleTimeoutMillis: 30_000,
  connectionTimeoutMillis: 15_000,
  application_name: 'fitclub-api',
});

pool.on('error', (err) => {
  console.error('[db] idle client error', err.message);
});

export async function q<T extends QueryResultRow = any>(text: string, params: unknown[] = []): Promise<T[]> {
  const res = await pool.query<T>(text, params as any[]);
  return res.rows;
}

export async function one<T extends QueryResultRow = any>(text: string, params: unknown[] = []): Promise<T | null> {
  const rows = await q<T>(text, params);
  return rows[0] ?? null;
}

export async function scalar<T = any>(text: string, params: unknown[] = []): Promise<T | null> {
  const row = await one<Record<string, T>>(text, params);
  if (!row) return null;
  const keys = Object.keys(row);
  return keys.length ? row[keys[0]] : null;
}

export async function tx<T>(fn: (c: PoolClient) => Promise<T>): Promise<T> {
  const client = await pool.connect();
  try {
    await client.query('begin');
    const out = await fn(client);
    await client.query('commit');
    return out;
  } catch (err) {
    try { await client.query('rollback'); } catch { /* ignore */ }
    throw err;
  } finally {
    client.release();
  }
}

export async function ping(): Promise<boolean> {
  try {
    await pool.query('select 1');
    return true;
  } catch {
    return false;
  }
}
