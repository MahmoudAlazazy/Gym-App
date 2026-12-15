// Figures that have to reconcile. A coach's head count is one number shown in
// three places: the coach card in the client app, the coaches list in the
// console and the coach's own dashboard. It has to be counted from the
// subscriptions that are active now, because the stored column is only
// refreshed when an admin approves or rejects.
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

const COACH_ID = '33333333-3333-3333-3333-333333333333';

/** The auth middleware's own read, told apart from the coaches query. */
const authRow = (user) => ({ match: 'coalesce(u.token_version, 0)', rows: [user] });

/** The coaches row as the database holds it: the stored count is stale. */
const coachRow = {
  user_id: COACH_ID,
  full_name: 'Hassan',
  display_name: null,
  email: 'h@example.com',
  phone: null,
  avatar_url: null,
  headline: 'Strength',
  bio: null,
  specialty: 'strength',
  city: 'Sohag',
  specialities: null,
  years_experience: 5,
  rating: '4.5',
  reviews_count: 3,
  clients_count: 99,
  cover_url: null,
  is_listed: true,
  approval_status: 'approved',
  commission_percent: '10',
  applied_at: null,
  joined_at: null,
  account_status: 'active',
};

test('the coach directory counts active clients instead of the stored column', async () => {
  const db = makeDb([
    authRow(CLIENT),
    { match: 'select count(*)::text as count from api.coaches c', rows: [{ count: '1' }] },
    // The lateral count answers 2 for this coach, while the row says 99.
    { match: 'left join lateral (', rows: [{ ...coachRow, clients_count: 2 }] },
  ]);
  const { server, base } = await bootApp(db);
  try {
    const res = await call(base, '/api/v1/client/coaches', { token: token({ sub: CLIENT.id, role: 'client' }) });
    assert.equal(res.status, 200);
    assert.equal(res.json.data.items[0].clients_count, 2);
    const reads = db.calls.map((c) => c.text).join('\n');
    assert.match(reads, /s\.status = 'active'/, 'the count comes from active subscriptions');
    assert.doesNotMatch(reads, /c\.clients_count/, 'the stored column is not read');
  } finally {
    server.close();
  }
});

test('one coach profile counts active clients the same way', async () => {
  const db = makeDb([
    authRow(CLIENT),
    { match: 'from api.coaches c join api.users u on u.id = c.user_id', rows: [{ ...coachRow, clients_count: 2 }] },
    { match: 'from api.plans where coach_id', rows: [] },
  ]);
  const { server, base } = await bootApp(db);
  try {
    const res = await call(base, `/api/v1/client/coaches/${COACH_ID}`, { token: token({ sub: CLIENT.id, role: 'client' }) });
    assert.equal(res.status, 200);
    assert.equal(res.json.data.coach.clients_count, 2);
    const reads = db.calls.map((c) => c.text).join('\n');
    assert.match(reads, /s\.status = 'active'/);
    assert.doesNotMatch(reads, /c\.clients_count/);
  } finally {
    server.close();
  }
});

test('the console coach page counts the active subscriptions it just read', async () => {
  const subs = [
    { client_id: 'a', status: 'active' },
    { client_id: 'a', status: 'canceled' },
    { client_id: 'b', status: 'canceled' },
  ];
  const db = makeDb([
    authRow(ADMIN),
    { match: 'from api.coaches c join api.users u on u.id = c.user_id where c.user_id', rows: [coachRow] },
    { match: 'from api.plans where coach_id', rows: [] },
    { match: 'from api.subscriptions s', rows: subs },
    { match: 'from api.payments where coach_id', rows: [{ gross_cents: '0', payments: 0, currency: 'EGP' }] },
  ]);
  const { server, base } = await bootApp(db);
  try {
    const res = await call(base, `/api/v1/admin/coaches/${COACH_ID}`, { token: token({ sub: ADMIN.id, role: 'admin' }) });
    assert.equal(res.status, 200);
    assert.equal(res.json.data.coach.clients_count, 1, 'one client is active; the stored 99 is not used');
  } finally {
    server.close();
  }
});
