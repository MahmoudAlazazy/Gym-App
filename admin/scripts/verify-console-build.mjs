/**
 * Proves the console the API serves is the console in the source.
 *
 * The finding this closes: the build committed under backend/public/console was
 * older than the code, so two screens existed in the source and not in the thing
 * an admin actually opened. A build that is not compared with its source drifts
 * again the first time someone forgets. This compares every file the build just
 * produced with the copy in the repository, byte for byte.
 */
import { createHash } from 'node:crypto';
import { readdirSync, readFileSync, statSync } from 'node:fs';
import { join, relative } from 'node:path';

const BUILT = 'dist';
const COMMITTED = '../backend/public/console';

function walk(dir, base = dir, out = []) {
  for (const entry of readdirSync(dir)) {
    const full = join(dir, entry);
    if (statSync(full).isDirectory()) walk(full, base, out);
    else out.push(relative(base, full));
  }
  return out.sort();
}

function digest(file) {
  return createHash('sha256').update(readFileSync(file)).digest('hex');
}

let built;
let committed;
try {
  built = walk(BUILT);
} catch {
  console.error(`No build in ${BUILT}. Run: CONSOLE_BASE=/console/ npm run build`);
  process.exit(1);
}
try {
  committed = walk(COMMITTED);
} catch {
  console.error(`No committed console in ${COMMITTED}.`);
  process.exit(1);
}

const missing = built.filter((file) => !committed.includes(file));
const extra = committed.filter((file) => !built.includes(file));
const changed = built.filter((file) => committed.includes(file) && digest(join(BUILT, file)) !== digest(join(COMMITTED, file)));

if (missing.length || extra.length || changed.length) {
  console.error('The console served by the API is not this source.');
  for (const file of missing) console.error(`  missing from the committed build: ${file}`);
  for (const file of extra) console.error(`  left over from an older build: ${file}`);
  for (const file of changed) console.error(`  differs: ${file}`);
  console.error('\nRebuild it: CONSOLE_BASE=/console/ npm run build && rm -rf ../backend/public/console && cp -r dist ../backend/public/console');
  process.exit(1);
}

console.log(`The committed console matches the build: ${built.length} files.`);
