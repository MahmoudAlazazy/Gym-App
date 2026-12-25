#!/usr/bin/env node
/**
 * Move the blobs that are still in the database into the bucket.
 *
 * Every row uploaded before object storage went in carries its bytes in
 * `api.uploads.data`. This moves them one by one: put the object, then point the
 * row at it and empty the column. Nothing else about the row changes, so every
 * URL already handed out keeps working - the read route checks for a path first
 * and falls back to the column.
 *
 * It is safe to run twice: a row that already has a `storage_path` is skipped.
 *
 *   # what it would do, and how much of it (the default - touches nothing)
 *   DATABASE_URL=... SUPABASE_URL=... SUPABASE_SERVICE_ROLE_KEY=... \
 *     node scripts/move-uploads-to-storage.mjs
 *
 *   # do it, in batches of 25, keeping the bytes in the column as a safety net
 *   ... node scripts/move-uploads-to-storage.mjs --apply --batch=25 --keep-bytes
 *
 *   # do it and empty the column as it goes (what frees the 232 MB)
 *   ... node scripts/move-uploads-to-storage.mjs --apply
 *
 * Not run by anything. It waits for a decision on the existing files.
 */
import fs from 'node:fs';
import pg from 'pg';

const args = process.argv.slice(2);
const apply = args.includes('--apply');
const keepBytes = args.includes('--keep-bytes');
const batchArg = args.find((a) => a.startsWith('--batch='));
const BATCH = Math.max(1, Math.min(200, Number(batchArg ? batchArg.split('=')[1] : 25)));

const DATABASE_URL = process.env.DATABASE_URL;
const SUPABASE_URL = (process.env.SUPABASE_URL || '').replace(/\/+$/, '');
const KEY = process.env.SUPABASE_SERVICE_ROLE_KEY;
const BUCKET = process.env.SUPABASE_BUCKET || 'uploads';
const CA_FILE = process.env.DATABASE_CA_FILE || '';

if (!DATABASE_URL) {
  console.error('DATABASE_URL is required');
  process.exit(1);
}
if (apply && (!SUPABASE_URL || !KEY)) {
  console.error('--apply needs SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY');
  process.exit(1);
}

const client = new pg.Client({
  connectionString: DATABASE_URL.replace(/sslmode=\w+/g, 'sslmode=no-verify'),
  ssl: DATABASE_URL.includes('sslmode=no-verify') || !DATABASE_URL.includes('sslmode')
    ? undefined
    : CA_FILE
    ? { ca: fs.readFileSync(CA_FILE, 'utf8'), rejectUnauthorized: true }
    : { rejectUnauthorized: true },
});
await client.connect();

const totals = await client.query(
  `select count(*)::int as rows,
          coalesce(sum(octet_length(data)),0)::bigint as bytes,
          count(*) filter (where storage_path is not null)::int as already_moved
     from api.uploads`,
);
const t = totals.rows[0];
console.log('uploads:', t.rows, '| already in the bucket:', t.already_moved, '| still in the column:', t.rows - t.already_moved);
console.log('bytes in the column:', Number(t.bytes), '(', (Number(t.bytes) / 1048576).toFixed(1), 'MB )');

if (!apply) {
  const byKind = await client.query(
    `select mime, count(*)::int as rows, coalesce(sum(octet_length(data)),0)::bigint as bytes
       from api.uploads where storage_path is null group by 1 order by 3 desc`,
  );
  console.log('by type:', byKind.rows.map((r) => `${r.mime} ${r.rows} (${(Number(r.bytes) / 1048576).toFixed(1)} MB)`).join(', '));
  console.log('dry run: nothing was moved. Add --apply to do it.');
  await client.end();
  process.exit(0);
}

let moved = 0;
let movedBytes = 0;
for (;;) {
  const { rows } = await client.query(
    `select id, owner_id, mime, data from api.uploads
      where storage_path is null order by created_at asc limit $1`,
    [BATCH],
  );
  if (!rows.length) break;
  for (const row of rows) {
    const path = `${row.owner_id}/${row.id}`;
    const put = await fetch(`${SUPABASE_URL}/storage/v1/object/${BUCKET}/${path}`, {
      method: 'POST',
      headers: { authorization: `Bearer ${KEY}`, apikey: KEY, 'content-type': row.mime, 'x-upsert': 'true' },
      body: new Uint8Array(row.data),
    });
    if (!put.ok) {
      console.error(`failed ${row.id}: ${put.status} ${(await put.text()).slice(0, 120)}`);
      continue;
    }
    await client.query(
      keepBytes
        ? `update api.uploads set storage_path = $2 where id = $1`
        : `update api.uploads set storage_path = $2, data = ''::bytea where id = $1`,
      [row.id, path],
    );
    moved += 1;
    movedBytes += row.data.length;
    if (moved % 100 === 0) console.log('moved', moved, '(', (movedBytes / 1048576).toFixed(1), 'MB )');
  }
}
console.log('done. moved', moved, 'files,', (movedBytes / 1048576).toFixed(1), 'MB', keepBytes ? '(bytes kept in the column)' : '(column emptied)');
await client.end();
