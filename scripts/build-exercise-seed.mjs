#!/usr/bin/env node
// Builds the paste-ready exercise catalogue seed from the MIT-lineage subset of
// the openGym catalogue (entries with "textSource": "exercisedb").
//
// What it takes: id, name, body part, equipment, target muscle, secondary
// muscles, category, instructions, plus the per-row flags that differ from the
// table defaults (is_hold, is_assisted, track_by, needs_kit).
// What it refuses: descriptions (every description in that catalogue is
// openGym's own AGPL text) and all media (proprietary, not reusable).
//
// Output: one compact seed_exercises.sql plus seed_NN.sql parts small enough
// for the Supabase SQL editor, each wrapped in its own transaction.
//
// Usage: node scripts/build-exercise-seed.mjs <catalogue/exercises dir> <out dir>
import { readdirSync, readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';

const [dir, outDir] = process.argv.slice(2);
if (!dir || !outDir) {
  console.error('usage: build-exercise-seed.mjs <catalogue/exercises dir> <out dir>');
  process.exit(1);
}

const ATTRIBUTION =
  'Exercise data from ExerciseDB v1 (AscendAPI), via hasaneyldrm/exercises-dataset, MIT License. Copyright (c) 2026 Hasan Emir Yildirim.';

const q = (v) => `'${String(v).replace(/'/g, "''")}'`;
const arr = (a) => (a && a.length ? `array[${a.map(q).join(',')}]` : `'{}'::text[]`);

const rows = [];
const flags = [];
const skipped = { variantStub: 0, agplText: 0, noInstructions: 0 };

for (const f of readdirSync(dir).sort()) {
  if (!f.endsWith('.json')) continue;
  const d = JSON.parse(readFileSync(join(dir, f), 'utf8'));
  if (d.variantOf) { skipped.variantStub++; continue; }
  if (d.textSource !== 'exercisedb') { skipped.agplText++; continue; }
  const instructions = (d.instructions || []).filter(Boolean);
  if (!instructions.length) { skipped.noInstructions++; continue; }

  // Only the columns a row actually needs. Everything else keeps its default:
  // description null, is_hold/is_assisted false, track_by null, needs_kit '{}'.
  rows.push(
    `(${q(d.id)},${q(d.name)},${q(d.bodyPart)},${q(d.equipment)},${q(d.target)},` +
    `${arr(d.secondaryMuscles)},${q(d.category)},${arr(instructions)},'exercisedb','MIT')`
  );

  const hold = d.hold ? 'true' : 'false';
  const assisted = d.assisted ? 'true' : 'false';
  const track = d.track === 'distance' ? q('distance') : 'null';
  const needs = arr(d.needs);
  const hasNeeds = !!(d.needs && d.needs.length);
  if (hold !== 'false' || assisted !== 'false' || track !== 'null' || hasNeeds) {
    flags.push(`(${q(d.id)},${hold},${assisted},${track},${needs})`);
  }
}

const ATTRIBUTION_UPDATE = `update public.exercise_catalogue
   set source_attribution = ${q(ATTRIBUTION)}
 where source = 'exercisedb' and source_attribution is null;`;

const FLAGS_UPDATE = flags.length
  ? `-- Flags that differ from the table defaults (is_hold, is_assisted, track_by, needs_kit).
update public.exercise_catalogue c
   set is_hold = v.is_hold,
       is_assisted = v.is_assisted,
       track_by = v.track_by,
       needs_kit = v.needs_kit
  from (values
${flags.map((f) => '    ' + f).join(',\n')}
  ) as v(id, is_hold, is_assisted, track_by, needs_kit)
 where c.id = v.id;`
  : '';

const COLS = `  (id, name, body_part, equipment, target_muscle, secondary_muscles,
   category, instructions, source, source_license)`;

// --- split into parts -------------------------------------------------------
// Target ~150 KB per part so the Supabase SQL editor never sees a large payload.
const TARGET = 150 * 1024;
const parts = [];
let cur = [];
let curBytes = 0;
for (const r of rows) {
  const b = Buffer.byteLength(r) + 2; // row + ",\n"
  if (curBytes + b > TARGET && cur.length) {
    parts.push(cur);
    cur = [];
    curBytes = 0;
  }
  cur.push(r);
  curBytes += b;
}
if (cur.length) parts.push(cur);

const pad = (n) => String(n).padStart(2, '0');
const total = parts.length;
const written = [];

parts.forEach((part, i) => {
  const n = i + 1;
  const last = n === total;
  const head = `-- ============================================================
-- seed_${pad(n)}.sql  (part ${n} of ${total}) - exercise catalogue
--
-- Run supabase/schema.sql first, then these parts in numeric order:
--   seed_01.sql, seed_02.sql ... seed_${pad(total)}.sql
-- Each part is its own transaction. If a part fails, only that part is
-- undone; re-running it is safe because rows already present are skipped.
-- Text only, MIT-licensed exercise text. No images, no video: exercise media
-- is uploaded by coaches to Storage.
--
-- Attribution (also in the app credits and the README):
--   ${ATTRIBUTION}
-- ============================================================

begin;

insert into public.exercise_catalogue
${COLS}
values
`;
  const body = part.join(',\n') + '\n';
  const tail =
    `on conflict (id) do nothing;\n\n` +
    `${ATTRIBUTION_UPDATE}\n` +
    (last && FLAGS_UPDATE ? `\n${FLAGS_UPDATE}\n` : '') +
    `\ncommit;\n`;
  const text = head + body + tail;
  const name = `seed_${pad(n)}.sql`;
  writeFileSync(join(outDir, name), text);
  written.push({ name, bytes: Buffer.byteLength(text), rows: part.length });
});

// --- one single file, same compact rows (for anyone pasting outside an editor)
const single = `-- ============================================================
-- seed_exercises.sql - exercise catalogue, ${rows.length} rows, one statement.
--
-- Run supabase/schema.sql first.
-- NOTE: this single file is ${(Buffer.byteLength(rows.join(',\n')) / 1024 / 1024).toFixed(2)} MB and is too large for the
-- Supabase SQL editor. There, run seed_01.sql ... seed_${pad(total)}.sql instead.
-- It is here for psql, the CLI (supabase db push) and any other client.
--
-- Text only, MIT-licensed exercise text. Attribution:
--   ${ATTRIBUTION}
-- ============================================================

begin;

insert into public.exercise_catalogue
${COLS}
values
${rows.join(',\n')}
on conflict (id) do nothing;

${ATTRIBUTION_UPDATE}
${FLAGS_UPDATE ? '\n' + FLAGS_UPDATE + '\n' : ''}
commit;
`;
writeFileSync(join(outDir, 'seed_exercises.sql'), single);
written.push({ name: 'seed_exercises.sql', bytes: Buffer.byteLength(single), rows: rows.length });

console.error(JSON.stringify({ rows: rows.length, flagRows: flags.length, parts: total, ...skipped }, null, 0));
for (const w of written) {
  console.log(`${w.name}\t${(w.bytes / 1024).toFixed(1)} KB\t${w.rows} rows`);
}
