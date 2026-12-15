// Import the FIT CLUB exercise catalogue from the folder in the repo.
//
// Reads catalogue/catalogue/{exercises,i18n/ar.json,media}, stores every still
// and clip in api.uploads (so the apps never touch GitHub), and upserts one row
// per folder id: the 5,632 named exercises and the 922 variant demos, which
// keep their own media and are named after the movement they show.
//
//   node seeds/import_exercise_catalogue.mjs [path-to-catalogue-root]
//
// Idempotent and resumable: ids are uuid v5 of the folder id, media already
// stored is skipped, and every write is an upsert. Batched, because the
// database is across the network and 13k single-row round trips do not fit in
// a session.
import fs from 'node:fs';
import path from 'node:path';
import { createHash } from 'node:crypto';
import pg from 'pg';
import 'dotenv/config';

const ROOT = process.argv[2] || path.join(process.cwd(), '..', 'catalogue', 'catalogue');
const NAMESPACE = '6f9619ff-8b86-d011-b42d-00c04fc964ff';
const MEDIA_BATCH = 200;
const ROW_BATCH = 200;

function uuidv5(name) {
  const ns = Buffer.from(NAMESPACE.replace(/-/g, ''), 'hex');
  const h = createHash('sha1').update(Buffer.concat([ns, Buffer.from(name, 'utf8')])).digest();
  const b = Buffer.from(h.subarray(0, 16));
  b[6] = (b[6] & 0x0f) | 0x50;
  b[8] = (b[8] & 0x3f) | 0x80;
  const hex = b.toString('hex');
  return `${hex.slice(0, 8)}-${hex.slice(8, 12)}-${hex.slice(12, 16)}-${hex.slice(16, 20)}-${hex.slice(20)}`;
}

const readJson = (p) => JSON.parse(fs.readFileSync(p, 'utf8'));

const exerciseDir = path.join(ROOT, 'exercises');
const stillDir = path.join(ROOT, 'media', 'still');
const clipDir = path.join(ROOT, 'media', 'clip');
const ar = readJson(path.join(ROOT, 'i18n', 'ar.json'));
const taxonomy = readJson(path.join(ROOT, '..', 'ar', 'taxonomy_ar.json'));
// The folder calls the muscle vocabulary "muscle"; the column is target_muscle.
const targetAr = taxonomy.muscle || taxonomy.target || {};
const bodyAr = taxonomy.body_part || {};
const equipAr = taxonomy.equipment || {};

// Every folder record, keyed by its id.
const records = new Map();
for (const file of fs.readdirSync(exerciseDir)) {
  if (!file.endsWith('.json')) continue;
  const row = readJson(path.join(exerciseDir, file));
  records.set(row.id, row);
}

const named = [...records.values()].filter((r) => r.name);
const byId = new Map(named.map((r) => [r.id, r]));

// Six names repeat in the folder. The lowest id keeps the plain name; the other
// carries its own id, so a person can tell the two apart.
const nameCount = new Map();
for (const r of named) nameCount.set(r.name, (nameCount.get(r.name) || 0) + 1);
const seen = new Map();
const disambiguated = [];
const suffix = new Map();
for (const r of [...named].sort((a, b) => a.id.localeCompare(b.id))) {
  if ((nameCount.get(r.name) || 0) > 1) {
    if (!seen.has(r.name)) {
      seen.set(r.name, r.id);
    } else {
      disambiguated.push({ id: r.id, name: r.name, kept: seen.get(r.name) });
      suffix.set(r.id, r.id);
    }
  }
}

function rowFor(record) {
  const isVariant = !record.name;
  const src = isVariant ? byId.get(record.variantOf) : record;
  if (!src) return null;
  const arEntry = ar[src.id] || {};
  const arName = arEntry.name || null;
  const tag = suffix.get(record.id);

  const baseName = src.name;
  const name = tag ? `${baseName} (${tag})` : baseName;
  const nameAr = arName ? (tag ? `${arName} (${tag})` : arName) : name;
  const still = path.join(stillDir, `${record.id}.webp`);
  const clip = path.join(clipDir, `${record.id}.mp4`);

  return {
    id: uuidv5(`fitclub-exercise:${record.id}`),
    source_id: record.id,
    name,
    // The variant is the same movement shown on the female demo model, so its
    // name says so in both languages: two rows must never read the same.
    name_ar: isVariant ? `${nameAr} (نسخة أنثى)` : nameAr,
    name_en: isVariant ? `${name} (female demo)` : name,
    body_part: src.bodyPart,
    equipment: src.equipment,
    target_muscle: src.target,
    secondary_muscles: src.secondaryMuscles || [],
    secondary_muscles_ar: (src.secondaryMuscles || []).map((m) => targetAr[m] || m),
    category: src.category,
    description: src.description ?? null,
    description_ar: arEntry.description ?? null,
    instructions: src.instructions || [],
    instructions_ar: Array.isArray(arEntry.instructions) ? arEntry.instructions : [],
    muscle_map: src.muscleMap ? JSON.stringify(src.muscleMap) : null,
    is_hold: Boolean(src.hold),
    is_assisted: Boolean(src.assisted),
    needs_kit: src.needs ? [].concat(src.needs) : [],
    track_by: src.track ?? null,
    variant_of: isVariant ? record.variantOf : null,
    is_variant: isVariant,
    still_path: fs.existsSync(still) ? still : null,
    clip_path: fs.existsSync(clip) ? clip : null,
  };
}

const rows = [];
for (const record of records.values()) {
  const row = rowFor(record);
  if (row) rows.push(row);
}

// Nothing may read the same twice. Any name still shared after the variant tag
// keeps the lowest folder id as it stands and the others carry their id, in
// each language separately.
const disambiguate = (key, field) => {
  const groups = new Map();
  for (const row of rows) {
    const value = row[field];
    if (!value) continue;
    if (!groups.has(value)) groups.set(value, []);
    groups.get(value).push(row);
  }
  const renamed = [];
  for (const [value, group] of groups) {
    if (group.length < 2) continue;
    group.sort((a, b) => a.source_id.localeCompare(b.source_id));
    for (const row of group.slice(1)) {
      row[field] = `${value} (${row.source_id})`;
      renamed.push({ field, id: row.source_id, kept: group[0].source_id, name: value });
    }
  }
  return renamed;
};

const renamed = [...disambiguate('en', 'name_en'), ...disambiguate('ar', 'name_ar')];
for (const row of rows) {
  row.name = row.name_en;
  delete row.name_en;
}

const client = new pg.Client({
  connectionString: (process.env.DATABASE_URL || '').replace(/[?&]sslmode=[^&]*/g, ''),
  ssl: { rejectUnauthorized: false },
});
await client.connect();

// 1. Taxonomy, so the filters have Arabic labels.
const kindRows = [];
for (const [kind, map] of [['body_part', bodyAr], ['equipment', equipAr], ['target', targetAr], ['muscle', targetAr]]) {
  let position = 0;
  for (const [key, label] of Object.entries(map)) kindRows.push([kind, key, label, position++]);
}
await client.query(
  `insert into api.exercise_taxonomy (kind, key, label_ar, position)
   select * from unnest($1::text[], $2::text[], $3::text[], $4::int[])
   on conflict (kind, key) do update set label_ar = excluded.label_ar, position = excluded.position`,
  [
    kindRows.map((r) => r[0]),
    kindRows.map((r) => r[1]),
    kindRows.map((r) => r[2]),
    kindRows.map((r) => r[3]),
  ],
);
console.log(`[import] taxonomy rows: ${kindRows.length}`);

// 2. Media into api.uploads. Existing files are skipped, so a second run costs
// one small query per batch instead of a re-upload.
const mediaJobs = [];
for (const row of rows) {
  if (row.still_path) {
    mediaJobs.push({
      id: uuidv5(`fitclub-media:${row.source_id}-still`),
      mime: 'image/webp',
      file: row.still_path,
      url: null,
    });
  }
  if (row.clip_path) {
    mediaJobs.push({
      id: uuidv5(`fitclub-media:${row.source_id}-clip`),
      mime: 'video/mp4',
      file: row.clip_path,
      url: null,
    });
  }
}

let stored = 0;
let skipped = 0;
for (let i = 0; i < mediaJobs.length; i += MEDIA_BATCH) {
  const batch = mediaJobs.slice(i, i + MEDIA_BATCH);
  const existing = new Set(
    (
      await client.query(`select id from api.uploads where id = any($1::uuid[])`, [
        batch.map((j) => j.id),
      ])
    ).rows.map((r) => r.id),
  );
  const todo = batch.filter((j) => !existing.has(j.id));
  skipped += batch.length - todo.length;
  if (todo.length) {
    await client.query(
      `insert into api.uploads (id, mime, byte_size, data)
       select * from unnest($1::uuid[], $2::text[], $3::int[], $4::bytea[])
       on conflict (id) do nothing`,
      [
        todo.map((j) => j.id),
        todo.map((j) => j.mime),
        todo.map((j) => fs.statSync(j.file).size),
        todo.map((j) => fs.readFileSync(j.file)),
      ],
    );
    stored += todo.length;
  }
  if ((i / MEDIA_BATCH) % 20 === 0) {
    console.log(`[import] media ${i + batch.length}/${mediaJobs.length} (stored ${stored}, already there ${skipped})`);
  }
}
console.log(`[import] media stored this run: ${stored}, already there: ${skipped}`);

// 3. The exercises themselves, one batch per statement, handed over as JSON so
// the array columns arrive intact (a two-dimensional Postgres array would be
// flattened by unnest and shift every column after it).
const RECORD_SHAPE = `id uuid, source_id text, name text, name_ar text,
  body_part text, equipment text, target_muscle text, secondary_muscles text[],
  secondary_muscles_ar text[], category text, description text, description_ar text,
  instructions text[], instructions_ar text[], media_path text, media_clip_path text,
  muscle_map jsonb, is_hold boolean, is_assisted boolean, needs_kit text[],
  track_by text, variant_of text, is_variant boolean`;

let written = 0;
for (let i = 0; i < rows.length; i += ROW_BATCH) {
  const batch = rows.slice(i, i + ROW_BATCH).map((row) => ({
    ...row,
    media_path: row.still_path ? `/api/v1/uploads/${uuidv5(`fitclub-media:${row.source_id}-still`)}` : null,
    media_clip_path: row.clip_path ? `/api/v1/uploads/${uuidv5(`fitclub-media:${row.source_id}-clip`)}` : null,
    muscle_map: row.muscle_map,
  }));
  await client.query(
    `insert into api.exercise_catalogue
       (id, source_id, name, name_ar, body_part, equipment, target_muscle,
        secondary_muscles, secondary_muscles_ar, category, description, description_ar,
        instructions, instructions_ar, media_path, media_clip_path, muscle_map,
        is_hold, is_assisted, needs_kit, track_by, variant_of, is_variant,
        is_visible, source, source_license, source_attribution)
     select id, source_id, name, name_ar, body_part, equipment, target_muscle,
            secondary_muscles, secondary_muscles_ar, category, description, description_ar,
            instructions, instructions_ar, media_path, media_clip_path, muscle_map,
            is_hold, is_assisted, needs_kit, track_by, variant_of, is_variant,
            true, 'fit-club-catalogue', 'FIT CLUB catalogue', 'FIT CLUB exercise catalogue'
       from jsonb_to_recordset($1::jsonb) as t(${RECORD_SHAPE})
     on conflict (id) do update set
       name = excluded.name,
       name_ar = excluded.name_ar,
       body_part = excluded.body_part,
       equipment = excluded.equipment,
       target_muscle = excluded.target_muscle,
       secondary_muscles = excluded.secondary_muscles,
       secondary_muscles_ar = excluded.secondary_muscles_ar,
       category = excluded.category,
       description = excluded.description,
       description_ar = excluded.description_ar,
       instructions = excluded.instructions,
       instructions_ar = excluded.instructions_ar,
       media_path = excluded.media_path,
       media_clip_path = excluded.media_clip_path,
       muscle_map = excluded.muscle_map,
       is_hold = excluded.is_hold,
       is_assisted = excluded.is_assisted,
       needs_kit = excluded.needs_kit,
       track_by = excluded.track_by,
       variant_of = excluded.variant_of,
       is_variant = excluded.is_variant,
       is_visible = true`,
    [JSON.stringify(batch)],
  );
  written += batch.length;
  if ((i / ROW_BATCH) % 5 === 0) console.log(`[import] rows ${written}/${rows.length}`);
}

// 4. Report.
const summary = await client.query(
  `select count(*)::int as total,
          count(*) filter (where is_variant)::int as variants,
          count(*) filter (where media_path is not null)::int as with_still,
          count(*) filter (where media_clip_path is not null)::int as with_clip,
          count(*) filter (where name_ar is not null)::int as with_arabic
     from api.exercise_catalogue where is_visible`,
);
const uploads = await client.query(
  `select count(*)::int as files, pg_size_pretty(sum(byte_size)::bigint) as bytes from api.uploads`,
);
const hidden = await client.query(
  `select count(*)::int as c from api.exercise_catalogue where not is_visible`,
);

console.log('[import] visible catalogue:', JSON.stringify(summary.rows[0]));
console.log('[import] uploads:', JSON.stringify(uploads.rows[0]));
console.log('[import] hidden old rows:', hidden.rows[0].c);
console.log('[import] duplicate names disambiguated:', JSON.stringify(renamed));

await client.end();
