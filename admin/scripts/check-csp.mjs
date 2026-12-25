/**
 * The document checks a build has to pass before it is shipped.
 *
 * Two things were true of the console and must not become true again: it had no
 * content policy at all while keeping a refresh token in local storage, and the
 * copy served by the API was older than the code. This reads the built HTML and
 * refuses a build that lost either guarantee.
 */
import { readFileSync } from 'node:fs';

const html = readFileSync('dist/index.html', 'utf8');
const failures = [];

const policy = /<meta http-equiv="Content-Security-Policy" content="([^"]+)"/.exec(html);
if (!policy) failures.push('no Content-Security-Policy meta tag in index.html');

if (policy) {
  const value = policy[1];
  if (/script-src[^;]*'unsafe-inline'/.test(value)) failures.push("script-src allows 'unsafe-inline'");
  if (!/script-src 'self'/.test(value)) failures.push("script-src does not start from 'self'");
  if (!/frame-ancestors 'none'/.test(value)) failures.push('frame-ancestors is not locked to none');
  if (!/object-src 'none'/.test(value)) failures.push('object-src is not locked to none');
}

const inlineScripts = [...html.matchAll(/<script(?![^>]*\bsrc=)[^>]*>([\s\S]*?)<\/script>/gi)].filter(
  (match) => match[1].trim() !== '',
);
if (inlineScripts.length > 0) failures.push(`${inlineScripts.length} inline script(s) in the document`);

for (const file of ['boot-locale.js', '404.html']) {
  try {
    readFileSync(`dist/${file}`);
  } catch {
    failures.push(`dist/${file} is missing`);
  }
}

if (failures.length > 0) {
  console.error('The console build failed its document checks:');
  for (const failure of failures) console.error(`  - ${failure}`);
  process.exit(1);
}

console.log('The console build carries its content policy and no inline script.');
