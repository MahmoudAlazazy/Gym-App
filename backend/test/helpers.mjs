// Test harness: boots the compiled app against an in-memory stand-in for the
// Postgres pool. Nothing here reaches a real database, so the tests are safe to
// run anywhere, including a fresh clone with no services.
import { createRequire } from 'node:module';
import http from 'node:http';
import jwt from 'jsonwebtoken';

const require = createRequire(import.meta.url);

export const JWT_SECRET = 'test-secret-that-is-long-enough-for-the-check';

/**
 * One fake pool object, reused by every test.
 *
 * The route modules capture the module object the first time they are required,
 * so the object has to stay the same across tests; only what it answers changes.
 * `setHandlers` swaps the query router underneath it.
 */
let handlers = [];
const calls = [];

function resolve(text, params) {
  calls.push({ text, params });
  for (const h of handlers) {
    if (text.includes(h.match)) return h.rows;
  }
  return [];
}

const fake = {
  get calls() {
    return calls;
  },
  q: async (text, params = []) => {
    const rows = resolve(text, params);
    return Array.isArray(rows) ? rows : [];
  },
  one: async (text, params = []) => {
    const rows = resolve(text, params);
    return Array.isArray(rows) ? rows[0] ?? null : rows ?? null;
  },
  scalar: async (text, params = []) => {
    const rows = resolve(text, params);
    const row = Array.isArray(rows) ? rows[0] : rows;
    return row ? Object.values(row)[0] ?? null : null;
  },
  tx: async (fn) => fn({ query: async () => ({ rows: [] }) }),
  ping: async () => true,
  pool: { query: async () => ({ rows: [], rowCount: 0 }), end: async () => undefined },
};

/** A query router: the first handler whose `match` appears in the SQL answers. */
export function makeDb(next = []) {
  handlers = next;
  calls.length = 0;
  return fake;
}

/** Load the app with the fake pool in place of dist/db.js. */
export function bootApp(db) {
  const dbPath = require.resolve('../dist/db.js');
  require.cache[dbPath] = { id: dbPath, filename: dbPath, loaded: true, exports: db, children: [], paths: [] };
  const { createApp } = require('../dist/app.js');
  const server = http.createServer(createApp());
  return new Promise((resolve) => server.listen(0, '127.0.0.1', () => resolve({ server, base: `http://127.0.0.1:${server.address().port}` })));
}

export function token(payload = {}, secret = JWT_SECRET) {
  return jwt.sign({ typ: 'access', tv: 0, ...payload }, secret, { expiresIn: 300 });
}

export async function call(base, path, { method = 'GET', body, token: bearer, headers = {} } = {}) {
  const res = await fetch(base + path, {
    method,
    headers: {
      Accept: 'application/json',
      ...(body ? { 'Content-Type': 'application/json' } : {}),
      ...(bearer ? { Authorization: `Bearer ${bearer}` } : {}),
      ...headers,
    },
    body: body ? JSON.stringify(body) : undefined,
  });
  const text = await res.text();
  let json = null;
  try { json = JSON.parse(text); } catch { /* html answers */ }
  return { status: res.status, headers: res.headers, json, text };
}
