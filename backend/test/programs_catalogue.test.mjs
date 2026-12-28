// The ready-made program catalogue answers for the level and the equipment at
// the same time, and the filters narrow one list rather than replacing it.
import test from 'node:test';
import assert from 'node:assert/strict';
import { bootApp, call, makeDb, token, JWT_SECRET } from './helpers.mjs';

process.env.JWT_SECRET = JWT_SECRET;
process.env.NODE_ENV = 'test';
process.env.CORS_ORIGINS = 'https://console.example';

const CLIENT_ID = '55555555-5555-4555-8555-555555555555';
const CLIENT = {
  id: CLIENT_ID,
  email: 'client@example.com',
  role: 'client',
  status: 'active',
  full_name: 'Client',
  avatar_url: null,
  coach_status: null,
  token_version: 0,
};
const authRow = { match: 'coalesce(u.token_version, 0)', rows: [CLIENT] };

const ROW = {
  id: 'p01',
  slug: 'beginner-ppl-gym',
  title: 'Beginner Push/Pull/Legs (Gym Equipment)',
  split: 'Push/Pull/Legs',
  level: 'beginner',
  equipment: 'gym',
  routine_count: 3,
  muscles: ['chest', 'back', 'upper legs'],
  goal: null,
  weeks: null,
  sort_order: 1,
};

test('the catalogue answers with its rows and a total', async () => {
  const db = makeDb([
    authRow,
    { match: 'select count(*)::text as count from api.program_catalogue', rows: [{ count: '26' }] },
    { match: 'order by sort_order asc', rows: [ROW] },
  ]);
  const { server, base } = await bootApp(db);
  try {
    const res = await call(base, '/api/v1/programs/catalogue', {
      token: token({ sub: CLIENT_ID, role: 'client' }),
    });
    assert.equal(res.status, 200);
    assert.equal(res.json.data.total, 26);
    assert.equal(res.json.data.items.length, 1);
    assert.equal(res.json.data.items[0].split, 'Push/Pull/Legs');
    assert.equal(res.json.data.items[0].routine_count, 3);
    const count = db.calls.find((c) => c.text.includes('select count(*)::text as count from api.program_catalogue'));
    assert.doesNotMatch(count.text, /level = /);
    assert.doesNotMatch(count.text, /equipment = /);
  } finally {
    server.close();
  }
});

test('level and equipment narrow the same list', async () => {
  const db = makeDb([
    authRow,
    { match: 'select count(*)::text as count from api.program_catalogue', rows: [{ count: '6' }] },
    { match: 'order by sort_order asc', rows: [ROW] },
  ]);
  const { server, base } = await bootApp(db);
  try {
    const res = await call(
      base,
      '/api/v1/programs/catalogue?level=beginner&equipment=gym&q=push',
      { token: token({ sub: CLIENT_ID, role: 'client' }) },
    );
    assert.equal(res.status, 200);
    assert.equal(res.json.data.total, 6);
    const count = db.calls.find((c) => c.text.includes('select count(*)::text as count from api.program_catalogue'));
    assert.match(count.text, /level = \$2/);
    assert.match(count.text, /equipment = \$3/);
    assert.deepEqual(count.params, ['%push%', 'beginner', 'gym']);
  } finally {
    server.close();
  }
});

test('a level the catalogue does not use is refused before the database', async () => {
  const db = makeDb([authRow]);
  const { server, base } = await bootApp(db);
  try {
    const res = await call(base, '/api/v1/programs/catalogue?level=expert', {
      token: token({ sub: CLIENT_ID, role: 'client' }),
    });
    assert.equal(res.status, 400);
  } finally {
    server.close();
  }
});

test('the filter values come with their counts', async () => {
  const db = makeDb([
    authRow,
    { match: "where is_visible and level is not null", rows: [{ value: 'advanced', count: 7 }] },
    { match: 'where is_visible and equipment is not null', rows: [{ value: 'gym', count: 12 }] },
    { match: 'select count(*)::text as count from api.program_catalogue where is_visible', rows: [{ count: '26' }] },
  ]);
  const { server, base } = await bootApp(db);
  try {
    const res = await call(base, '/api/v1/programs/catalogue/meta', {
      token: token({ sub: CLIENT_ID, role: 'client' }),
    });
    assert.equal(res.status, 200);
    assert.equal(res.json.data.total, 26);
    assert.equal(res.json.data.levels[0].value, 'advanced');
    assert.equal(res.json.data.equipment[0].count, 12);
  } finally {
    server.close();
  }
});
