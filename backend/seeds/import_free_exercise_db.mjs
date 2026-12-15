// Imports the free-exercise-db catalogue into api.exercise_catalogue.
//
//   node seeds/import_free_exercise_db.mjs [path-to-exercises.json]
//
// The dataset is the JSON from https://github.com/yuhonas/free-exercise-db,
// released into the public domain under The Unlicense. Its IMAGES are not
// covered by that licence: the project says not to assume they are public
// domain, so this importer records the dataset and leaves media_path null. The
// admin's own GIF folder fills that column later, which is the clean swap:
// media_path is what the app reads, so nothing else has to change.
//
// Rows are matched on a normalised name, so re-running it is safe and the
// 1322 ExerciseDB rows already in the table are never duplicated or overwritten.

import fs from 'node:fs';
import pg from 'pg';

for (const line of fs.readFileSync('.env', 'utf8').split('\n')) {
  const m = line.match(/^([A-Z_]+)=(.*)$/);
  if (m) process.env[m[1]] = m[2].replace(/^"|"$/g, '');
}

const datasetPath = process.argv[2] ?? '/tmp/fedb.json';
const exercises = JSON.parse(fs.readFileSync(datasetPath, 'utf8'));

// free-exercise-db muscle names to the body part vocabulary the catalogue uses.
const MUSCLE_TO_BODY_PART = {
  abdominals: 'waist',
  hamstrings: 'upper legs',
  adductors: 'upper legs',
  quadriceps: 'upper legs',
  abductors: 'upper legs',
  glutes: 'upper legs',
  calves: 'lower legs',
  chest: 'chest',
  'lower back': 'waist',
  middle_back: 'back',
  lats: 'back',
  traps: 'back',
  neck: 'neck',
  biceps: 'upper arms',
  triceps: 'upper arms',
  forearms: 'lower arms',
  shoulders: 'shoulders',
};

// free-exercise-db equipment names to the catalogue's own vocabulary.
const EQUIPMENT = {
  'body only': 'body weight',
  barbell: 'barbell',
  dumbbell: 'dumbbell',
  cable: 'cable',
  machine: 'leverage machine',
  kettlebells: 'kettlebell',
  bands: 'band',
  'medicine ball': 'medicine ball',
  'exercise ball': 'exercise ball',
  'e-z curl bar': 'e-z curl bar',
  'foam roll': 'foam roll',
  other: 'other',
};

const normalise = (name) => name.toLowerCase().replace(/[^a-z0-9]+/g, ' ').trim();

const url = new URL(process.env.DATABASE_URL);
url.searchParams.set('sslmode', 'no-verify');
const client = new pg.Client({ connectionString: url.toString() });
await client.connect();

const existing = await client.query('select name from api.exercise_catalogue');
const have = new Set(existing.rows.map((r) => normalise(r.name)));

let inserted = 0;
let skipped = 0;
let withImages = 0;

for (const e of exercises) {
  if (!e.name || !e.id) continue;
  const key = normalise(e.name);
  if (have.has(key)) {
    skipped += 1;
    continue;
  }
  const primary = (e.primaryMuscles ?? [])[0] ?? 'full body';
  const bodyPart = MUSCLE_TO_BODY_PART[primary] ?? 'full body';
  const equipment = EQUIPMENT[e.equipment] ?? 'other';
  if ((e.images ?? []).length) withImages += 1;

  await client.query(
    `insert into api.exercise_catalogue
       (id, name, body_part, equipment, target_muscle, secondary_muscles, category,
        difficulty, description, instructions, media_path, is_hold, is_assisted,
        track_by, needs_kit, source, source_license, source_attribution)
     values ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,false,false,$12,'{}',$13,$14,$15)
     on conflict (id) do nothing`,
    [
      `fedb-${e.id}`,
      e.name,
      bodyPart,
      equipment,
      primary,
      e.secondaryMuscles ?? [],
      e.category ?? 'strength',
      e.level ?? null,
      e.force ?? null,
      e.instructions ?? [],
      null,
      e.mechanic === 'isolation' ? 'reps' : 'weight',
      'free-exercise-db',
      'Unlicense',
      'Exercise data from yuhonas/free-exercise-db, public domain under The Unlicense. '
        + 'Images in that project are not covered by that licence and are not imported.',
    ],
  );
  have.add(key);
  inserted += 1;
}

const total = await client.query('select count(*)::int as n from api.exercise_catalogue');
console.log(JSON.stringify({
  dataset: exercises.length,
  inserted,
  skippedExisting: skipped,
  datasetRowsWithImages: withImages,
  imagesImported: 0,
  catalogueRowsNow: total.rows[0].n,
}, null, 1));

await client.end();
