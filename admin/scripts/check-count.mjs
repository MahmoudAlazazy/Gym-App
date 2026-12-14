// Proves the count pattern the console uses works against the real project,
// on a table anon may read (plans). Not part of the app.
//
// Reads the project URL and key from .env.local (or the environment), so no
// credential lives in this file. Run it with:
//   node scripts/check-count.mjs
import { readFileSync } from 'node:fs';
import { createClient } from '@supabase/supabase-js';

function fromEnvFile() {
  const out = {};
  let text;
  try {
    text = readFileSync(new URL('../.env.local', import.meta.url), 'utf8');
  } catch {
    return out;
  }
  for (const line of text.split('\n')) {
    const match = /^\s*([A-Z0-9_]+)\s*=\s*(.*)\s*$/.exec(line);
    if (match) out[match[1]] = match[2].replace(/^['"]|['"]$/g, '');
  }
  return out;
}

const env = { ...fromEnvFile(), ...process.env };
const url = env.VITE_SUPABASE_URL;
const key = env.VITE_SUPABASE_ANON_KEY;

if (!url || !key) {
  console.error('Set VITE_SUPABASE_URL and VITE_SUPABASE_ANON_KEY in .env.local, or export them.');
  process.exit(1);
}

const client = createClient(url, key, { auth: { persistSession: false } });

const head = await client.from('plans').select('*', { count: 'exact', head: true });
const rows = await client.from('plans').select('id, name').limit(3);
const view = await client.from('platform_revenue_monthly').select('month').limit(1);

console.log('head count:', head.count, 'error:', head.error?.message ?? 'none');
console.log('rows read:', rows.data?.length, 'error:', rows.error?.message ?? 'none');
console.log('revenue view error code:', view.error?.code ?? 'none', '|', view.error?.message ?? 'no error');
