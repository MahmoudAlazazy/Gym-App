// Money, on a real database.
//
// Every other test in this folder runs against a stand-in for the pool, so no
// statement here was ever executed before it reached production. This one runs
// the actual migrations and the actual SQL against a Postgres you point it at:
//
//   createdb fitclub_test
//   DATABASE_URL_TEST=postgresql://postgres@/fitclub_test?host=/tmp/pgdata npm run test:db
//
// Without DATABASE_URL_TEST it skips, so `npm test` stays runnable anywhere.
//
// What it pins: each kind of money is charged its own admin rate, `basis`
// decides which kind the platform takes from, a coach's personal rate never
// reaches coach-subscription money, and a payment with no client on it is a
// coach subscription without being told so.
import test from 'node:test';
import assert from 'node:assert/strict';

const URL = process.env.DATABASE_URL_TEST;
const skip = URL ? false : 'set DATABASE_URL_TEST to run the database tests';

test('each kind of money at its own rate', { skip }, async (t) => {
  process.env.DATABASE_URL = URL;
  process.env.DATABASE_SSL = 'false';
  process.env.JWT_SECRET = process.env.JWT_SECRET || 'test-secret-that-is-long-enough-for-the-check';
  process.env.NODE_ENV = 'test';

  const { runMigrations } = await import('../dist/migrate.js');
  await runMigrations();

  const { q, one, pool } = await import('../dist/db.js');
  const { clientCoachPlatformCents, platformOwnedCents, platformShareCents, commissionPercent, recordPayment } = await import('../dist/domain.js');

  // One clean slate per run. Everything hangs off api.users, so the cascade
  // clears the money tables with it.
  await q(`truncate api.users cascade`);

  const coach = await one(`insert into api.users (email, password_hash, role, full_name, email_verified_at) values ('coach@test.local','x','coach','Coach',now()) returning id`);
  const client = await one(`insert into api.users (email, password_hash, role, full_name, email_verified_at) values ('client@test.local','x','client','Client',now()) returning id`);
  await q(`insert into api.coaches (user_id, approval_status) values ($1,'approved')`, [coach.id]);
  const plan = await one(`insert into api.plans (coach_id, name, price_cents, review_status) values ($1,'Monthly',190000,'approved') returning id`, [coach.id]);
  const sub = await one(`insert into api.subscriptions (client_id, coach_id, plan_id, status) values ($1,$2,$3,'active') returning id`, [client.id, coach.id, plan.id]);

  // 1,900 EGP from the client, 2,400 EGP from the coach for his own subscription.
  await recordPayment({ subscription_id: sub.id, client_id: client.id, coach_id: coach.id, amount_cents: 190000 });
  const coachPay = await recordPayment({ subscription_id: null, client_id: null, coach_id: coach.id, amount_cents: 240000 });
  assert.equal(coachPay.kind, 'coach_subscription', 'a payment with no client on it is a coach subscription');
  const clientPlan = await recordPayment({ subscription_id: null, client_id: client.id, coach_id: null, amount_cents: 50000 });
  assert.equal(clientPlan.kind, 'client_platform', 'a client with no coach pays the platform');

  const setRates = async (basis, coachPercent = null) => {
    await q(
      `insert into api.settings (key, value) values ('commission', $1::jsonb)
       on conflict (key) do update set value = excluded.value`,
      [JSON.stringify({ coach_subscription_percent: 12.5, client_payment_percent: 10, basis })],
    );
    await q(`update api.coaches set commission_percent = $2 where user_id = $1`, [coach.id, coachPercent]);
    const row = await one(`select value from api.settings where key = 'commission'`);
    return { ...row.value, basis: row.value.basis ?? null };
  };

  await t.test('the coach subscription is the platform\'s in full', async () => {
    const rates = await setRates('both');
    assert.equal(platformShareCents('coach_subscription', 240000, rates), 240000, 'no commission is taken from it');
  });

  await t.test('the client\'s own plan is the platform\'s in full', async () => {
    const rates = await setRates('both');
    assert.equal(platformShareCents('client_platform', 50000, rates), 50000, 'no commission is taken from it either');
  });

  await t.test('the commission applies to client -> coach only', async () => {
    const rates = await setRates('both');
    assert.equal(await clientCoachPlatformCents(rates), 23750, '1,900 at the 12.5% commission');
    assert.equal(await platformOwnedCents(), 290000, '2,400 + 500, untouched');
  });

  await t.test('a coach\'s own rate replaces the commission for his clients only', async () => {
    const rates = await setRates('both', 20);
    assert.equal(commissionPercent(rates, 20), 20);
    assert.equal(await clientCoachPlatformCents(rates), 38000, '1,900 at his own 20%');
    assert.equal(await platformOwnedCents(), 290000, 'his subscription is still the platform\'s in full');
  });

  await pool.end();
});
