/**
 * Node's ESM loader wants the extension; the source does not write one.
 *
 * The console's imports are extensionless because the bundler resolves them.
 * The compiled test build runs in Node instead, so this adds the extension to
 * every relative import in `.test-build` after `tsc` has written it.
 */
import { readdirSync, readFileSync, statSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';

function walk(dir, out = []) {
  for (const entry of readdirSync(dir)) {
    const full = join(dir, entry);
    if (statSync(full).isDirectory()) walk(full, out);
    else if (entry.endsWith('.js')) out.push(full);
  }
  return out;
}

let touched = 0;
for (const file of walk('.test-build')) {
  const before = readFileSync(file, 'utf8');
  const after = before.replace(/(from\s+['"])(\.\.?\/[^'"]+)(['"])/g, (match, start, target, end) =>
    target.endsWith('.js') ? match : `${start}${target}.js${end}`,
  );
  if (after !== before) {
    writeFileSync(file, after);
    touched += 1;
  }
}
console.log(`test build: ${touched} file(s) had their import extensions completed`);
