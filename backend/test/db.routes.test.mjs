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
  // The stream only hears anything when the Postgres listener is running, which
  // the server process starts at boot and a bare createApp() does not.
  const { startLiveChannel, stopLiveChannel } = await import('../dist/live.js');
  await startLiveChannel();

  const server = http.createServer(createApp());
  await new Promise((r) => server.listen(0, '127.0.0.1', r));
  const base = `http://127.0.0.1:${server.address().port}/api/v1`;
  const tok = (p) => jwt.sign({ typ: 'access', tv: 0, ...p }, SECRET, { expiresIn: 300 });
  const call = async (path, { method = 'GET', body, token, headers = {} } = {}) => {
    const r = await fetch(base + path, {
      method,
      headers: { accept: 'application/json', ...(body ? { 'content-type': 'application/json' } : {}), ...(token ? { authorization: `Bearer ${token}` } : {}), ...headers },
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

  await t.test('F-02: two signups sharing an idempotency key are two accounts, not one session', async () => {
    const key = 'shared-key-0001';
    const one1 = await call('/auth/register', {
      method: 'POST',
      headers: { 'idempotency-key': key },
      body: { email: 'first@test.local', password: 'LongEnough123', full_name: 'First', role: 'client' },
    });
    const two = await call('/auth/register', {
      method: 'POST',
      headers: { 'idempotency-key': key },
      body: { email: 'second@test.local', password: 'LongEnough123', full_name: 'Second', role: 'client' },
    });
    assert.equal(one1.status, 200);
    assert.equal(two.status, 200);
    assert.notEqual(two.body.user.email, one1.body.user.email, 'the second signup is its own account');
    assert.notEqual(two.body.access_token, one1.body.access_token, 'and its own session, not a replay of the first');
    const accounts = await one(`select count(*)::int as n from api.users where email in ('first@test.local','second@test.local')`);
    assert.equal(accounts.n, 2);
  });

  await t.test('F-15: deleting a message never takes a file that is not yours', async () => {
    const mine = await one(`insert into api.uploads (owner_id, mime, byte_size, data) values ($1,'image/jpeg',10,decode('00','hex')) returning id`, [client.id]);
    const theirs = await one(`insert into api.uploads (owner_id, mime, byte_size, data) values ($1,'image/jpeg',10,decode('00','hex')) returning id`, [coach.id]);
    // The client attaches the coach's file URL to a message of his own.
    const sent = await call('/client/chat', {
      method: 'POST',
      token: clientToken,
      body: { coach_id: coach.id, body: 'see this', attachment_url: `/uploads/${theirs.id}` },
    });
    assert.equal(sent.status, 200);
    const messageId = sent.body.message?.id ?? sent.body.id;
    const del = await call(`/client/chat/${messageId}?scope=everyone`, { method: 'DELETE', token: clientToken });
    assert.equal(del.status, 200);
    const theirFile = await one(`select count(*)::int as n from api.uploads where id = $1`, [theirs.id]);
    assert.equal(theirFile.n, 1, "the file that belongs to someone else is untouched");
    // And the same path does clean up the client's own attachment.
    const own = await call('/client/chat', {
      method: 'POST',
      token: clientToken,
      body: { coach_id: coach.id, body: 'mine', attachment_url: `/uploads/${mine.id}` },
    });
    const ownId = own.body.message?.id ?? own.body.id;
    await call(`/client/chat/${ownId}?scope=everyone`, { method: 'DELETE', token: clientToken });
    const myFile = await one(`select count(*)::int as n from api.uploads where id = $1`, [mine.id]);
    assert.equal(myFile.n, 0, 'his own attachment goes with his own message');
  });

  await t.test('F-13: a long message still reaches the live stream', async () => {
    const longBody = 'ط'.repeat(1999);
    const controller = new AbortController();
    const stream = await fetch(`${base}/coach/chat/${client.id}/stream`, {
      headers: { authorization: `Bearer ${coachToken}`, accept: 'text/event-stream' },
      signal: controller.signal,
    });
    assert.equal(stream.status, 200);
    const reader = stream.body.getReader();
    const decoder = new TextDecoder();
    let seen = '';
    const pump = (async () => {
      for (;;) {
        const { value, done } = await reader.read();
        if (done) return seen;
        seen += decoder.decode(value, { stream: true });
        if (seen.includes('event: message')) return seen;
      }
    })();

    const sent = await call('/client/chat', {
      method: 'POST',
      token: clientToken,
      body: { coach_id: coach.id, body: longBody },
    });
    assert.equal(sent.status, 200);

    const arrived = await Promise.race([pump, new Promise((r) => setTimeout(() => r('TIMEOUT'), 8000))]);
    controller.abort();
    assert.notEqual(arrived, 'TIMEOUT', 'the stream received nothing');
    assert.ok(arrived.includes('event: message'), 'the stream carried the message');
    assert.ok(arrived.includes(sent.body.message.id), 'and it is the message that was just sent');
  });

  await stopLiveChannel();
  await new Promise((r) => server.close(r));
  await pool.end();
});
