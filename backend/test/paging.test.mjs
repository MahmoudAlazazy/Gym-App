// The roster and the meal library answer a page at a time.
//
// Both used to hand back every row the coach owned, so a coach with two hundred
// clients paid for all of them to see the first few. The page is asked for in
// the query, and `has_more` says whether there is another one, so a list can
// grow as it is scrolled.
import test from 'node:test';
import assert from 'node:assert/strict';
import { bootApp, call, makeDb, token, JWT_SECRET } from './helpers.mjs';

process.env.JWT_SECRET = JWT_SECRET;
process.env.NODE_ENV = 'test';
process.env.CORS_ORIGINS = 'https://console.example';

const COACH_ID = '44444444-4444-4444-4444-444444444444';
const COACH = {
  id: COACH_ID,
  email: 'coach@example.com',
  role: 'coach',
  status: 'active',
  full_name: 'Coach',
  avatar_url: null,
  coach_status: 'approved',
  token_version: 0,
};
const authRow = { match: 'coalesce(u.token_version, 0)', rows: [COACH] };

test('the roster answers one page and says whether more follow', async () => {
  const db = makeDb([
    authRow,
    { match: 'order by u.full_name limit', rows: [{ id: 'c1', full_name: 'A' }, { id: 'c2', full_name: 'B' }] },
    { match: 'select count(*)::int', rows: [{ n: 45 }] },
  ]);
  const { server, base } = await bootApp(db);
  try {
    const res = await call(base, '/api/v1/coach/clients?page=2&limit=2', { token: token({ sub: COACH_ID, role: 'coach' }) });
    assert.equal(res.status, 200);
    assert.equal(res.json.data.page, 2);
    assert.equal(res.json.data.limit, 2);
    assert.equal(res.json.data.total, 45);
    assert.equal(res.json.data.has_more, true);
    assert.equal(res.json.data.items.length, 2);
    const page = db.calls.find((c) => c.text.includes('order by u.full_name limit'));
    assert.match(page.text, /limit 2 offset 2/);
  } finally {
    server.close();
  }
});

test('the last page says there is nothing after it', async () => {
  const db = makeDb([
    authRow,
    { match: 'order by u.full_name limit', rows: [{ id: 'c3' }, { id: 'c4' }] },
    { match: 'select count(*)::int', rows: [{ n: 4 }] },
  ]);
  const { server, base } = await bootApp(db);
  try {
    const res = await call(base, '/api/v1/coach/clients?page=2&limit=2', { token: token({ sub: COACH_ID, role: 'coach' }) });
    assert.equal(res.status, 200);
    assert.equal(res.json.data.has_more, false);
  } finally {
    server.close();
  }
});

test('the meal library pages the same way', async () => {
  const db = makeDb([
    authRow,
    { match: 'from api.meals where coach_id = $1  order by name limit', rows: [{ id: 'm1', name: 'Rice' }] },
    { match: 'select count(*)::int from api.meals', rows: [{ n: 30 }] },
  ]);
  const { server, base } = await bootApp(db);
  try {
    const res = await call(base, '/api/v1/coach/meals?page=3&limit=10', { token: token({ sub: COACH_ID, role: 'coach' }) });
    assert.equal(res.status, 200);
    assert.equal(res.json.data.page, 3);
    assert.equal(res.json.data.has_more, false);
    const page = db.calls.find((c) => c.text.includes('from api.meals where coach_id') && c.text.includes('order by name limit'));
    assert.match(page.text, /limit 10 offset 20/);
  } finally {
    server.close();
  }
});

test('a page limit over the cap is refused, not clamped silently', async () => {
  const db = makeDb([authRow]);
  const { server, base } = await bootApp(db);
  try {
    const res = await call(base, '/api/v1/coach/clients?limit=500', { token: token({ sub: COACH_ID, role: 'coach' }) });
    assert.equal(res.status, 400);
  } finally {
    server.close();
  }
});
