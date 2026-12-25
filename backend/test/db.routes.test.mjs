// The routes that touch history, against a real database.
//
// Three fixes are only real if the SQL under them is real: a deleted template
// must leave the client's training history standing (F-01), a cancelled
// subscription must leave the coach's counter at the truth (F-28), and a list
// that grew without a page must answer page, limit, total and has_more (F-24).
// Every other test here runs on a stand-in pool, so none of this was ever
// executed before it reached production.
//
//   createdb fitclub_test
//   DATABASE_URL_TEST=postgresql://postgres@/fitclub_test?host=/tmp/pgdata npm run test:db
import test from 'node:test';
import assert from 'node:assert/strict';
import http from 'node:http';
import jwt from 'jsonwebtoken';

const URL = process.env.DATABASE_URL_TEST;
const skip = URL ? false : 'set DATABASE_URL_TEST to run the database tests';
const SECRET = 'test-secret-that-is-long-enough-for-the-check';

test('routes on a real database', { skip }, async (t) => {
  process.env.DATABASE_URL = URL;
  process.env.DATABASE_SSL = 'false';
  process.env.JWT_SECRET = SECRET;
  process.env.NODE_ENV = 'test';
  process.env.CORS_ORIGINS = 'https://console.example';

  const { runMigrations } = await import('../dist/migrate.js');
  await runMigrations();
  const { q, one, pool } = await import('../dist/db.js');
  const { createApp } = await import('../dist/app.js');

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
  const coach = await one(`insert into api.users (email,password_hash,role,full_name,email_verified_at) values ('c@test.local','x','coach','Coach',now()) returning id`);
  const client = await one(`insert into api.users (email,password_hash,role,full_name,email_verified_at) values ('u@test.local','x','client','Client',now()) returning id`);
  await q(`insert into api.coaches (user_id, approval_status) values ($1,'approved')`, [coach.id]);
  const coachToken = tok({ sub: coach.id, role: 'coach' });
  const clientToken = tok({ sub: client.id, role: 'client' });

  await t.test('F-01: retiring a template leaves the client history standing', async () => {
    const workout = await one(`insert into api.workouts (coach_id, title) values ($1,'Push day') returning id`, [coach.id]);
    const assignment = await one(`insert into api.workout_assignments (workout_id, client_id, coach_id) values ($1,$2,$3) returning id`, [workout.id, client.id, coach.id]);
    await q(`insert into api.workout_logs (assignment_id, client_id, set_number, reps, weight_kg) values ($1,$2,1,10,60)`, [assignment.id, client.id]);

    const res = await call(`/coach/workouts/${workout.id}`, { method: 'DELETE', token: coachToken });
    assert.equal(res.status, 200);
    assert.equal(res.body.status, 'archived');

    const after = await one(`select archived_at from api.workouts where id = $1`, [workout.id]);
    assert.ok(after && after.archived_at, 'the template row is still there and archived');
    const kept = await one(`select count(*)::int as n from api.workout_logs where assignment_id = $1`, [assignment.id]);
    assert.equal(kept.n, 1, 'the logged set survived');
    const stillAssigned = await one(`select count(*)::int as n from api.workout_assignments where id = $1`, [assignment.id]);
    assert.equal(stillAssigned.n, 1, 'the assignment survived');
    const listed = await call('/coach/workouts', { token: coachToken });
    assert.equal((listed.body.items || []).some((w) => w.id === workout.id), false, 'and it is gone from the list');
  });

  await t.test('F-28: the coach counter follows a cancelled subscription', async () => {
    const plan = await one(`insert into api.plans (coach_id, name, price_cents, review_status) values ($1,'Monthly',190000,'approved') returning id`, [coach.id]);
    const sub = await one(
      `insert into api.subscriptions (client_id, coach_id, plan_id, status, started_at, current_period_end)
       values ($1,$2,$3,'active', now(), now() + interval '30 days') returning id`,
      [client.id, coach.id, plan.id],
    );
    await q(`update api.coaches set clients_count = 1 where user_id = $1`, [coach.id]);
    const res = await call(`/client/subscriptions/${sub.id}/cancel`, { method: 'POST', token: clientToken, body: {} });
    assert.equal(res.status, 200);
    const row = await one(`select clients_count from api.coaches where user_id = $1`, [coach.id]);
    assert.equal(Number(row.clients_count), 0, 'the stored counter is back to the truth');
  });

  await t.test('F-24: a list that grew answers page, limit, total and has_more', async () => {
    for (let i = 0; i < 3; i += 1) {
      await q(
        `insert into api.payments (coach_id, client_id, amount_cents, status, kind)
         values ($1,$2,1000,'paid','client_payment')`,
        [coach.id, client.id],
      );
    }
    const first = await call('/coach/payments?page=1&limit=2', { token: coachToken });
    assert.equal(first.status, 200);
    assert.equal(first.body.items.length, 2);
    assert.equal(first.body.total, 3);
    assert.equal(first.body.has_more, true);
    const second = await call('/coach/payments?page=2&limit=2', { token: coachToken });
    assert.equal(second.body.items.length, 1);
    assert.equal(second.body.has_more, false);
  });

  await t.test('F-04: one review, one payment, and the second approval is refused', async () => {
    const admin = await one(`insert into api.users (email,password_hash,role,full_name,email_verified_at) values ('a@test.local','x','admin','Admin',now()) returning id`);
    const adminToken = tok({ sub: admin.id, role: 'admin' });
    const plan = await one(`select id from api.plans where coach_id = $1 limit 1`, [coach.id]);
    const sub = await one(
      `insert into api.subscriptions (client_id, coach_id, plan_id, status, receipt_url)
       values ($1,$2,$3,'pending','https://example.test/r.jpg') returning id`,
      [client.id, coach.id, plan.id],
    );
    const first = await call(`/admin/subscriptions/${sub.id}/approve`, { method: 'POST', token: adminToken, body: {} });
    assert.equal(first.status, 200);
    assert.equal(first.body.status, 'activated');
    // The second review is answered, not repeated: same outcome, no second row.
    const second = await call(`/admin/subscriptions/${sub.id}/approve`, { method: 'POST', token: adminToken, body: {} });
    assert.equal(second.body.status, 'already_active', 'the second review changes nothing');
    const paid = await one(`select count(*)::int as n from api.payments where subscription_id = $1`, [sub.id]);
    assert.equal(paid.n, 1, 'one period, one payment row');
    const subRow = await one(`select status from api.subscriptions where id = $1`, [sub.id]);
    assert.equal(subRow.status, 'active');
  });

  await t.test('F-22: the coach home tells current clients apart from clients ever', async () => {
    const plan = await one(`select id from api.plans where coach_id = $1 limit 1`, [coach.id]);
    const other = await one(`insert into api.users (email,password_hash,role,full_name,email_verified_at) values ('u2@test.local','x','client','Client Two',now()) returning id`);
    await q(
      `insert into api.subscriptions (client_id, coach_id, plan_id, status, started_at, current_period_end)
       values ($1,$2,$3,'active', now(), now() + interval '30 days')`,
      [other.id, coach.id, plan.id],
    );
    // A third client whose subscription ended: he is still someone this coach
    // had, and he is not an active client today.
    const gone = await one(`insert into api.users (email,password_hash,role,full_name,email_verified_at) values ('u3@test.local','x','client','Client Three',now()) returning id`);
    await q(
      `insert into api.subscriptions (client_id, coach_id, plan_id, status, started_at, current_period_end, canceled_at)
       values ($1,$2,$3,'canceled', now() - interval '60 days', now() - interval '30 days', now() - interval '30 days')`,
      [gone.id, coach.id, plan.id],
    );
    const home = await call('/coach/home', { token: coachToken });
    assert.equal(home.status, 200);
    assert.equal(home.body.clients.total, 3, 'three distinct clients ever');
    assert.equal(home.body.clients.active, 2, 'two of them active now');
  });

  await new Promise((r) => server.close(r));
  await pool.end();
});
