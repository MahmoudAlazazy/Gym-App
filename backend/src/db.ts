import fs from 'node:fs';
import path from 'node:path';
import { Pool, PoolClient, QueryResultRow } from 'pg';
import { env } from './env';

/**
 * TLS to the database, verified.
 *
 * The database is Supabase, and its certificate is signed by Supabase's own
 * authority, which Node does not ship. Without that certificate the only way to
 * connect is `rejectUnauthorized: false`, which encrypts the traffic but lets
 * anyone between the API and the database stand in for it. So the authority is
 * shipped with the code (`certs/supabase-ca-2021.crt`, public material, not a
 * secret) and the connection verifies the host it reaches.
 *
 * `sslmode` is deleted from the URL rather than rewritten: pg 8.16 already
 * treats `require` as `verify-full`, the driver warns that v9 restores libpq
 * semantics, and a URL parameter that quietly changes meaning under a routine
 * upgrade is not something to depend on. The `ssl` object below is the whole
 * policy, in one place, and the URL carries none.
 */
function caCertificate(): string {
  const fromEnv = process.env.DATABASE_CA_CERT;
  if (fromEnv && fromEnv.includes('BEGIN CERTIFICATE')) return fromEnv;
  const file = path.join(__dirname, '..', 'certs', 'supabase-ca-2021.crt');
  try {
    return fs.readFileSync(file, 'utf8');
  } catch {
    // Failing loudly is the point: a silent downgrade to an unverified
    // connection is exactly the failure this replaces.
    throw new Error(
      `No database CA certificate. Set DATABASE_CA_CERT, or ship ${file}. ` +
        'Refusing to connect without verifying the server certificate.',
    );
  }
}

export function connectionString(url: string): string {
  try {
    const parsed = new URL(url);
    parsed.searchParams.delete('sslmode');
    return parsed.toString();
  } catch {
    return url;
  }
}

/** The ssl option every connection in this process uses. */
export function sslConfig(): { ca: string; rejectUnauthorized: true } | undefined {
  if (!env.databaseSsl) return undefined;
  return { ca: caCertificate(), rejectUnauthorized: true };
}

export const pool = new Pool({
  connectionString: connectionString(env.databaseUrl),
  ssl: sslConfig(),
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
