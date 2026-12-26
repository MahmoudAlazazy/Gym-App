// Approving a receipt, on a real database, through the service that now owns it.
//
// The route handler used to hold the transaction. It moved to
// services/subscriptions.ts with the rules unchanged, so these are the rules:
// one review, one outcome, one payment row - even when two admins click at once.
import test from 'node:test';
import assert from 'node:assert/strict';

const URL = process.env.DATABASE_URL_TEST;
const skip = URL ? false : 'set DATABASE_URL_TEST to run the database tests';

test('one review, one outcome', { skip }, async () => {
  process.env.DATABASE_URL = URL;
  process.env.DATABASE_SSL = 'false';
  process.env.JWT_SECRET = 'test-secret-that-is-long-enough-for-the-check';
  process.env.NODE_ENV = 'test';

  const { runMigrations } = await import('../dist/migrate.js');
  await runMigrations();
  const { q, one, pool } = await import('../dist/db.js');
  const { approveSubscription, rejectSubscription } = await import('../dist/services/subscriptions.js');

  await q(`truncate api.users cascade`);

  const coach = await one(`insert into api.users (email,password_hash,role,full_name,email_verified_at) values ('sc@test.local','x','coach','Coach',now()) returning id`);
  const client = await one(`insert into api.users (email,password_hash,role,full_name,email_verified_at) values ('su@test.local','x','client','Client',now()) returning id`);
  const admin = await one(`insert into api.users (email,password_hash,role,full_name,email_verified_at) values ('sa@test.local','x','admin','Admin',now()) returning id`);
  await q(`insert into api.coaches (user_id, approval_status) values ($1,'approved')`, [coach.id]);
  const plan = await one(`insert into api.plans (coach_id, name, price_cents, currency, interval_months, review_status) values ($1,'Monthly',150000,'EGP',1,'approved') returning id`, [coach.id]);
  const pending = () =>
    one(`insert into api.subscriptions (client_id, coach_id, plan_id, status, receipt_url) values ($1,$2,$3,'pending','https://example.test/r.pdf') returning id`, [client.id, coach.id, plan.id]);

  const who = { id: admin.id, email: 'sa@test.local' };

  // One approval: access, the money row and the counter, together.
  const sub = await pending();
  const first = await approveSubscription(who, sub.id);
  assert.equal(first.status, 'activated');
  const payments = await q(`select amount_cents, kind, status, method from api.payments where subscription_id = $1`, [sub.id]);
  assert.equal(payments.length, 1, 'exactly one payment row');
  assert.deepEqual({ ...payments[0] }, { amount_cents: 150000, kind: 'client_payment', status: 'paid', method: 'transfer_receipt' });
  const counter = await one(`select clients_count from api.coaches where user_id = $1`, [coach.id]);
  assert.equal(Number(counter.clients_count), 1, 'the coach counter followed');

  // A second click answers, and writes nothing.
  const again = await approveSubscription(who, sub.id);
  assert.equal(again.status, 'already_active');
  const stillOne = await q(`select count(*)::int as n from api.payments where subscription_id = $1`, [sub.id]);
  assert.equal(stillOne[0].n, 1, 'no second payment for the same period');

  // A rejected row is not a pending one.
  const rejected = await pending();
  await rejectSubscription(who, rejected.id, 'receipt unreadable');
  await assert.rejects(() => approveSubscription(who, rejected.id), (e) => e.status === 409);

  // Two admins at once: the row locks, one wins, one payment exists.
  const race = await pending();
  const results = await Promise.allSettled([approveSubscription(who, race.id), approveSubscription(who, race.id)]);
  const fulfilled = results.filter((r) => r.status === 'fulfilled').length;
  const raced = await q(`select count(*)::int as n from api.payments where subscription_id = $1`, [race.id]);
  assert.equal(raced[0].n, 1, 'one payment row even under a race');
  assert.ok(fulfilled >= 1, 'at least one approval succeeded');

  await pool.end();
});
