import { env } from './env';

/**
 * Files live in object storage, not in a database column.
 *
 * A bytea column means every read of a photo pulls it through Postgres, every
 * backup carries it, and the free plan's memory is the ceiling on how big a
 * clip can be. The row keeps a path; the bytes sit in Supabase Storage, which
 * is the same project the database already lives in.
 *
 * Both settings are optional. With no key the API keeps the old behaviour -
 * bytes in the row - so a local run, the test suite and a rollback all still
 * work. Nothing here decides anything else: the routes keep their paths, their
 * answers and their limits.
 */

export function storageConfigured(): boolean {
  return Boolean(env.supabaseUrl && env.supabaseServiceKey);
}

function objectUrl(path: string): string {
  const base = env.supabaseUrl.replace(/\/+$/, '');
  return `${base}/storage/v1/object/${env.supabaseBucket}/${path.replace(/^\/+/, '')}`;
}

function authHeaders(extra: Record<string, string> = {}): Record<string, string> {
  return { authorization: `Bearer ${env.supabaseServiceKey}`, apikey: env.supabaseServiceKey, ...extra };
}

export async function putObject(path: string, bytes: Buffer, mime: string): Promise<void> {
  const res = await fetch(objectUrl(path), {
    method: 'POST',
    headers: authHeaders({ 'content-type': mime, 'x-upsert': 'true', 'cache-control': 'max-age=31536000' }),
    body: new Uint8Array(bytes),
  });
  if (!res.ok) {
    const detail = await res.text().catch(() => '');
    throw new Error(`storage upload failed (${res.status}) ${detail.slice(0, 200)}`);
  }
}

/** The bytes of one object. A range is passed through, because a video player asks for one. */
export async function getObject(path: string, range?: string): Promise<{ bytes: Buffer; contentRange: string | null; status: number }> {
  const res = await fetch(objectUrl(path), { headers: authHeaders(range ? { range } : {}) });
  if (!res.ok) throw new Error(`storage read failed (${res.status})`);
  const buf = Buffer.from(await res.arrayBuffer());
  return { bytes: buf, contentRange: res.headers.get('content-range'), status: res.status };
}

export async function removeObject(path: string): Promise<void> {
  const res = await fetch(objectUrl(path), { method: 'DELETE', headers: authHeaders() });
  // A missing object is the outcome we wanted.
  if (!res.ok && res.status !== 404) throw new Error(`storage delete failed (${res.status})`);
}
