/**
 * The console's list of endpoints, generated from the API's own contract.
 *
 * The finding: seventeen hand-written response shapes and a path list nobody
 * checked against the server. A typo in a path is a 404 at runtime, on a screen
 * that then looks empty; a route the API dropped is a screen that quietly stops
 * working. This reads `openapi.json` — the document the API itself serves at
 * `/openapi.json` — and writes the paths and methods as a TypeScript union, so
 * `apiRequest` refuses a path the API does not have, at build time.
 *
 * The document carries no JSON Schemas (its responses are described in prose),
 * so there is no response model to generate: what can be checked is the surface,
 * and that is what this checks.
 *
 * Run: npm run gen:types          (rewrites src/lib/api.generated.ts)
 *      npm run gen:types -- --check  (fails when the file is out of date)
 */
import { readFileSync, writeFileSync } from 'node:fs';

const SOURCE = 'openapi.json';
const TARGET = 'src/lib/api.generated.ts';

const doc = JSON.parse(readFileSync(SOURCE, 'utf8'));
const paths = Object.keys(doc.paths ?? {}).sort();
const methods = ['get', 'post', 'put', 'patch', 'delete'];

const lines = [];
lines.push('/**');
lines.push(' * Generated from openapi.json. Do not edit: run `npm run gen:types`.');
lines.push(' *');
lines.push(' * The API is the authority on what exists. This file is how the console finds');
lines.push(' * out before a person does.');
lines.push(' */');
lines.push('');
lines.push('/** Every path the API serves, exactly as the API writes it. */');
lines.push('export type ApiPath =');
for (const path of paths) lines.push(`  | '${path}'`);
lines.push('  ;');
lines.push('');
lines.push('/** A path with its id filled in, which is how a detail screen asks. */');
lines.push('export type ApiPathFilled =');
lines.push('  | ApiPath');
for (const path of paths) {
  if (!path.includes('{')) continue;
  const parts = path.split(/\{[^}]+\}/);
  const template = parts.map((part) => part.replace(/`/g, '\\`')).join('${string}');
  lines.push(`  | \`${template}\``);
}
lines.push('  ;');
lines.push('');
lines.push('/** A path with a query string on it, which the typed call still accepts. */');
lines.push('export type ApiPathWithQuery = ApiPathFilled | `${ApiPathFilled}?${string}`;');
lines.push('');
lines.push('/** Which methods each path answers, and whether it needs a session. */');
lines.push('export const API_OPERATIONS: Record<ApiPath, readonly string[]> = {');
for (const path of paths) {
  const verbs = Object.keys(doc.paths[path])
    .filter((key) => methods.includes(key))
    .map((key) => key.toUpperCase())
    .sort();
  lines.push(`  '${path}': [${verbs.map((verb) => `'${verb}'`).join(', ')}],`);
}
lines.push('};');
lines.push('');
lines.push(`/** The contract this file was generated from, for a reader who wants the whole of it. */`);
lines.push(`export const API_TITLE = ${JSON.stringify(doc.info?.title ?? '')};`);
lines.push(`export const API_VERSION = ${JSON.stringify(doc.info?.version ?? '')};`);
lines.push(`export const API_PATH_COUNT = ${paths.length};`);
lines.push('');

const output = lines.join('\n');
const check = process.argv.includes('--check');

if (check) {
  let current = '';
  try {
    current = readFileSync(TARGET, 'utf8');
  } catch {
    console.error(`${TARGET} is missing. Run: npm run gen:types`);
    process.exit(1);
  }
  if (current !== output) {
    console.error(`${TARGET} does not match ${SOURCE}. Run: npm run gen:types`);
    process.exit(1);
  }
  console.log(`The generated endpoint list matches the contract: ${paths.length} paths.`);
  process.exit(0);
}

writeFileSync(TARGET, output);
console.log(`Wrote ${TARGET}: ${paths.length} paths from ${SOURCE}.`);
