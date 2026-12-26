// Who may touch what, on a real database.
//
// The audit's authorization findings were fixed behind a fake pool, where a
// query is answered by whatever the test wrote down. These run the real routes
// against real rows with two coaches and two clients, and check the boundary
// between them: not "the guard exists" but "this account gets nothing of that
// one's".
import test from 'node:test';
import assert from 'node:assert/strict';
import http from 'node:http';
import jwt from 'jsonwebtoken';

const URL = process.env.DATABASE_URL_TEST;
const skip = URL ? false : 'set DATABASE_URL_TEST to run the database tests';
const SECRET = 'test-secret-that-is-long-enough-for-the-check';

test('the boundary between two accounts', { skip }, async (t) => {
  process.env.DATABASE_URL = URL;
  process.env.DATABASE_SSL = 'false';
  process.env.JWT_SECRET = SECRET;
  process.env.NODE_ENV = 'test';
  process.env.CORS_ORIGINS = 'https://console.example';

  const { runMigrations } = await import('../dist/migrate.js');
  await runMigrations();
  const { q, one, pool } = await import('../dist/db.js');
  const { createApp } = await import('../dist/app.js');
  const { startLiveChannel, stopLiveChannel } = await import('../dist/live.js');
  await startLiveChannel();

  const server = http.createServer(createApp());
  await new Promise((r) => server.listen(0, '127.0.0.1', r));
  const base = `http://127.0.0.1:${server.address().port}/api/v1`;
  const tok = (p) => jwt.sign({ typ: 'access', tv: 0, ...p }, SECRET, { expiresIn: 300 });
  const call = async (path, { method = 'GET', body, token } = {}) => {
    const r = await fetch(base + path, {
      method,
      headers: { accept: 'application/json', ...(body ? { 'content-type': 'application/json' } : {}), ...(token ? { authorization: `Bearer ${token}` } : {}) },
      body: body ? JSON.stringify(body) : undefined,
    });
    const text = await r.text();
    let b; try { b = JSON.parse(text); } catch { b = text; }
    return { status: r.status, body: b && typeof b === 'object' && 'data' in b ? b.data : b };
  };

  await q(`truncate api.users cascade`);

  const mk = async (email, role) =>
    one(`insert into api.users (email,password_hash,role,full_name,email_verified_at) values ($1,'x',$2,$2,now()) returning id`, [email, role]);
  const coachA = await mk('ca@test.local', 'coach');
  const coachB = await mk('cb@test.local', 'coach');
  const clientA = await mk('ua@test.local', 'client');
  const clientB = await mk('ub@test.local', 'client');
  const admin = await mk('ad@test.local', 'admin');
  for (const c of [coachA, coachB]) {
    await q(`insert into api.coaches (user_id, approval_status) values ($1,'approved')`, [c.id]);
  }
  const tA = tok({ sub: coachA.id, role: 'coach' });
  const tB = tok({ sub: coachB.id, role: 'coach' });
  const uA = tok({ sub: clientA.id, role: 'client' });
  const uB = tok({ sub: clientB.id, role: 'client' });
  const tAdmin = tok({ sub: admin.id, role: 'admin' });

  const planA = await one(`insert into api.plans (coach_id, name, price_cents, review_status) values ($1,'A plan',100000,'approved') returning id`, [coachA.id]);
  const subB = await one(
    `insert into api.subscriptions (client_id, coach_id, plan_id, status, started_at, current_period_end)
     values ($1,$2,$3,'active', now(), now() + interval '30 days') returning id`,
    [clientB.id, coachB.id, planA.id],
  );
  const workoutB = await one(`insert into api.workouts (coach_id, title) values ($1,'B push') returning id`, [coachB.id]);

  await t.test('a coach reads nothing of another coach client', async () => {
    const res = await call(`/coach/clients/${clientB.id}`, { token: tA });
    assert.ok([403, 404].includes(res.status), `expected a refusal, got ${res.status}`);
    assert.ok(!JSON.stringify(res.body ?? {}).includes('ub@test.local'), 'and no trace of the other client');
  });

  await t.test('a coach edits nothing of another coach workout', async () => {
    const res = await call(`/coach/workouts/${workoutB.id}`, { method: 'PATCH', token: tA, body: { title: 'hijacked' } });
    assert.ok([403, 404].includes(res.status), `expected a refusal, got ${res.status}`);
    const row = await one(`select title from api.workouts where id = $1`, [workoutB.id]);
    assert.equal(row.title, 'B push', 'the row is untouched');
  });

  await t.test('a client cancels only his own subscription', async () => {
    const res = await call(`/client/subscriptions/${subB.id}/cancel`, { method: 'POST', token: uA, body: {} });
    assert.ok([403, 404].includes(res.status), `expected a refusal, got ${res.status}`);
    const row = await one(`select status from api.subscriptions where id = $1`, [subB.id]);
    assert.equal(row.status, 'active', 'the other client subscription is still active');
  });

  await t.test('a client and a coach are refused on the admin surface', async () => {
    for (const [who, token] of [['client', uA], ['coach', tA]]) {
      const res = await call('/admin/stats', { token });
      assert.equal(res.status, 403, `${who} must be refused on the admin surface`);
    }
    const ok = await call('/admin/stats', { token: tAdmin });
    assert.equal(ok.status, 200, 'the admin is allowed');
  });

  await t.test('a token for one account cannot borrow another role', async () => {
    // The claim says admin; the row says client. The guard reads the row.
    const forged = tok({ sub: clientA.id, role: 'admin' });
    const res = await call('/admin/stats', { token: forged });
    assert.equal(res.status, 403, 'a role claim that the account does not have is refused');
  });

  await t.test('an upload belongs to the account that made it', async () => {
    const upload = await one(
      `insert into api.uploads (owner_id, mime, byte_size, data)
       values ($1,'image/png',3,decode('00ff00','hex')) returning id`,
      [clientA.id],
    );
    const other = await call(`/uploads/${upload.id}`, { method: 'DELETE', token: uB });
    assert.ok([403, 404].includes(other.status), `expected a refusal, got ${other.status}`);
    const still = await one(`select count(*)::int as n from api.uploads where id = $1`, [upload.id]);
    assert.equal(still.n, 1, 'the file is still there');
    const own = await call(`/uploads/${upload.id}`, { method: 'DELETE', token: uA });
    assert.equal(own.status, 200, 'the owner can delete his own');
  });

  server.close();
  await stopLiveChannel().catch(() => undefined);
  await pool.end();
});
