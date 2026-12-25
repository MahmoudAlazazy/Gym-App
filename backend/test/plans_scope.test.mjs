// A plan is not only a coach's price list any more. The club writes plans of its
// own: one for every coach, or one made for a single coach. A coach still writes
// his own and still waits for the admin's approval. What a client sees on a
// coach's page is that coach's approved plans plus the club's own, and a plan the
// club owns is bought through the coach whose page it was on.
import test from 'node:test';
import assert from 'node:assert/strict';
import { bootApp, call, makeDb, token, JWT_SECRET } from './helpers.mjs';

process.env.JWT_SECRET = JWT_SECRET;
process.env.NODE_ENV = 'test';
process.env.CORS_ORIGINS = 'https://console.example';

const CLIENT = {
  id: '11111111-1111-1111-1111-111111111111',
  email: 'c@example.com',
  role: 'client',
  status: 'active',
  full_name: 'C',
  avatar_url: null,
  coach_status: null,
  token_version: 0,
};
const ADMIN = { ...CLIENT, id: '22222222-2222-2222-2222-222222222222', role: 'admin', email: 'a@example.com' };
const COACH = { ...CLIENT, id: '33333333-3333-3333-3333-333333333333', role: 'coach', email: 'h@example.com', coach_status: 'approved' };
const OTHER_COACH_ID = '44444444-4444-4444-4444-444444444444';

const authRow = (user) => ({ match: 'coalesce(u.token_version, 0)', rows: [user] });

const clubPlan = {
  id: '55555555-5555-5555-5555-555555555555',
  coach_id: null,
  origin: 'admin',
  name: 'Club monthly',
  price_cents: 80000,
  currency: 'EGP',
  interval_months: 1,
  is_active: true,
  review_status: 'approved',
};

const coachPlan = {
  ...clubPlan,
  id: '66666666-6666-6666-6666-666666666666',
  coach_id: COACH.id,
  origin: 'admin',
  name: 'Ahmed monthly',
};

const insertOf = (db) => db.calls.filter((c) => c.text.includes('insert into api.subscriptions')).pop();

test('a plan of the club own is bought through the coach whose page it was on', async () => {
  const db = makeDb([
    authRow(CLIENT),
    { match: 'select * from api.plans where id = $1 and is_active', rows: [clubPlan] },
    { match: 'from api.coaches where user_id = $1 and approval_status', rows: [{ user_id: OTHER_COACH_ID }] },
    { match: 'from api.subscriptions where client_id = $1 and status in', rows: [] },
    { match: 'insert into api.subscriptions', rows: [{ ...clubPlan, id: 'sub' }] },
  ]);
  const { server, base } = await bootApp(db);
  try {
    const res = await call(base, '/api/v1/client/subscriptions', {
      method: 'POST',
      token: token({ sub: CLIENT.id, role: 'client' }),
      body: { plan_id: clubPlan.id, coach_id: OTHER_COACH_ID },
    });
    assert.equal(res.status, 200);
    const insert = insertOf(db);
    assert.equal(insert.params[1], OTHER_COACH_ID, 'the subscription is held by the coach the client bought from');
    assert.equal(insert.params[2], clubPlan.id);
  } finally {
    server.close();
  }
});

test('a plan of the club own with no coach named is refused instead of guessed', async () => {
  const db = makeDb([
    authRow(CLIENT),
    { match: 'select * from api.plans where id = $1 and is_active', rows: [clubPlan] },
  ]);
  const { server, base } = await bootApp(db);
  try {
    const res = await call(base, '/api/v1/client/subscriptions', {
      method: 'POST',
      token: token({ sub: CLIENT.id, role: 'client' }),
      body: { plan_id: clubPlan.id },
    });
    assert.equal(res.status, 400);
    assert.equal(insertOf(db), undefined, 'nothing is written without a coach to deliver it');
  } finally {
    server.close();
  }
});

test('a plan made for one coach is held by that coach, not the one the app sent', async () => {
  const db = makeDb([
    authRow(CLIENT),
    { match: 'select * from api.plans where id = $1 and is_active', rows: [coachPlan] },
    { match: 'from api.subscriptions where client_id = $1 and status in', rows: [] },
    { match: 'insert into api.subscriptions', rows: [{ id: 'sub' }] },
  ]);
  const { server, base } = await bootApp(db);
  try {
    const res = await call(base, '/api/v1/client/subscriptions', {
      method: 'POST',
      token: token({ sub: CLIENT.id, role: 'client' }),
      body: { plan_id: coachPlan.id, coach_id: OTHER_COACH_ID },
    });
    assert.equal(res.status, 200);
    assert.equal(insertOf(db).params[1], COACH.id);
  } finally {
    server.close();
  }
});

test('a coach page lists his approved plans and the club own', async () => {
  const db = makeDb([
    authRow(CLIENT),
    { match: 'from api.plans where (coach_id = $1 or coach_id is null)', rows: [coachPlan, clubPlan] },
  ]);
  const { server, base } = await bootApp(db);
  try {
    const res = await call(base, `/api/v1/client/coaches/${COACH.id}/plans`, {
      token: token({ sub: CLIENT.id, role: 'client' }),
    });
    assert.equal(res.status, 200);
    assert.equal(res.json.data.items.length, 2);
    const read = db.calls.map((c) => c.text).join('\n');
    assert.match(read, /coach_id is null/, 'the club own plans are part of the list');
    assert.match(read, /review_status = 'approved'/);
  } finally {
    server.close();
  }
});

test('the admin writes a plan for every coach and it is on sale at once', async () => {
  const db = makeDb([
    authRow(ADMIN),
    { match: 'insert into api.plans', rows: [{ ...clubPlan }] },
  ]);
  const { server, base } = await bootApp(db);
  try {
    const res = await call(base, '/api/v1/admin/plans', {
      method: 'POST',
      token: token({ sub: ADMIN.id, role: 'admin' }),
      body: { name: 'Club monthly', price_cents: 80000, interval_months: 1 },
    });
    assert.equal(res.status, 200);
    const insert = db.calls.find((c) => c.text.includes('insert into api.plans'));
    assert.equal(insert.params[0], null, 'no coach means every coach');
    assert.equal(insert.params[1], ADMIN.id, 'the admin is the author');
    assert.match(insert.text, /'admin'/);
    assert.match(insert.text, /'approved'/, 'the admin wrote it, so there is nothing to review');
  } finally {
    server.close();
  }
});

test('a plan made for one coach has to name a coach who exists', async () => {
  const db = makeDb([
    authRow(ADMIN),
    { match: 'select user_id from api.coaches where user_id = $1', rows: [] },
  ]);
  const { server, base } = await bootApp(db);
  try {
    const res = await call(base, '/api/v1/admin/plans', {
      method: 'POST',
      token: token({ sub: ADMIN.id, role: 'admin' }),
      body: { name: 'Only for Ahmed', coach_id: OTHER_COACH_ID, price_cents: 80000, interval_months: 1 },
    });
    assert.equal(res.status, 404);
    assert.equal(db.calls.some((c) => c.text.includes('insert into api.plans')), false);
  } finally {
    server.close();
  }
});

test('a coach cannot edit a plan the admin made for him', async () => {
  const db = makeDb([authRow(COACH)]);
  const { server, base } = await bootApp(db);
  try {
    const res = await call(base, `/api/v1/coach/plans/${coachPlan.id}`, {
      method: 'PATCH',
      token: token({ sub: COACH.id, role: 'coach' }),
      body: { price_cents: 1000 },
    });
    assert.equal(res.status, 404);
    const read = db.calls.find((c) => c.text.includes('from api.plans where id = $1 and coach_id = $2'));
    assert.match(read.text, /origin = 'coach'/, 'his own plans are the only ones he can change');
    assert.equal(db.calls.some((c) => c.text.includes('update api.plans set')), false);
  } finally {
    server.close();
  }
});

test('a coach own plan is still written pending for the admin to approve', async () => {
  const db = makeDb([
    authRow(COACH),
    { match: 'insert into api.plans', rows: [{ ...coachPlan, origin: 'coach', review_status: 'pending' }] },
  ]);
  const { server, base } = await bootApp(db);
  try {
    const res = await call(base, '/api/v1/coach/plans', {
      method: 'POST',
      token: token({ sub: COACH.id, role: 'coach' }),
      body: { name: 'My monthly', price_cents: 70000, interval_months: 1 },
    });
    assert.equal(res.status, 200);
    const insert = db.calls.find((c) => c.text.includes('insert into api.plans'));
    assert.match(insert.text, /'coach'/);
    assert.match(insert.text, /'pending'/);
    assert.equal(insert.params[0], COACH.id);
  } finally {
    server.close();
  }
});
