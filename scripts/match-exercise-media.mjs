#!/usr/bin/env node
// Matches a folder of exercise media files to catalogue ids.
//
//   node scripts/match-exercise-media.mjs <folder> [catalogue.json] [alias.json]
//
// Writes exercise-media-manifest.json (id -> file) and prints every file it
// could not place. It never guesses: a file that does not match exactly, or
// through the reviewed alias table, is reported as unmatched and left alone.
import { readdirSync, readFileSync, writeFileSync } from 'node:fs';
import { join, extname, basename } from 'node:path';

const [dir, cataloguePath = 'catalogue/catalogue.json', aliasPath = 'catalogue/media-alias.json'] =
  process.argv.slice(2);
if (!dir) {
  console.error('usage: match-exercise-media.mjs <folder> [catalogue.json] [alias.json]');
  process.exit(1);
}

const ACCEPTED = new Set(['.gif', '.webp', '.mp4', '.webm', '.jpg', '.jpeg', '.png']);

const norm = (s) =>
  s.toLowerCase()
    .replace(/\(.*?\)/g, '')
    .replace(/[^a-z0-9 ]/g, ' ')
    .replace(/\b(the|a|an|with|on|to|of)\b/g, ' ')
    .replace(/\s+/g, ' ')
    .trim();

const catalogue = JSON.parse(readFileSync(cataloguePath, 'utf8'));
const alias = (() => {
  try { return JSON.parse(readFileSync(aliasPath, 'utf8')); } catch { return {}; }
})();

const byName = new Map();
for (const row of catalogue) byName.set(norm(row.name), row.id);

const manifest = {};
const unmatched = [];
const skipped = [];

for (const file of readdirSync(dir).sort()) {
  const ext = extname(file).toLowerCase();
  if (!ACCEPTED.has(ext)) { skipped.push({ file, reason: `extension ${ext} is not accepted` }); continue; }
  const stem = basename(file, ext);
  const key = norm(stem);
  const id = byName.get(key) ?? alias[key] ?? null;
  if (!id) { unmatched.push({ file, normalised: key }); continue; }
  // One clip per exercise: first one wins, and a second file is reported.
  if (manifest[id]) { skipped.push({ file, reason: `already matched to ${id}` }); continue; }
  manifest[id] = file;
}

writeFileSync('exercise-media-manifest.json',
  JSON.stringify({ matched: manifest, unmatched, skipped }, null, 2));

console.log(`matched ${Object.keys(manifest).length} of ${readdirSync(dir).length} files`);
if (unmatched.length) {
  console.log(`\nunmatched (${unmatched.length}) - rename to the catalogue name, or add to ${aliasPath}:`);
  for (const u of unmatched) console.log(`  ${u.file}   ->  "${u.normalised}"`);
}
if (skipped.length) {
  console.log(`\nskipped (${skipped.length}):`);
  for (const s of skipped) console.log(`  ${s.file}: ${s.reason}`);
}
