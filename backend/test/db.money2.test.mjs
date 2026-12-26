// Money, part two: the states around a payment, on a real database.
//
// Part one pins the three streams and their rates. This pins what the numbers do
// when money is not simply `paid`: a refund is not revenue, a failed attempt is
// not money at all, a coach's own rate never leaks into the stream that is the
// platform's in full, and a split always adds back up to the amount it split.
import test from 'node:test';
import assert from 'node:assert/strict';

const URL = process.env.DATABASE_URL_TEST;
const skip = URL ? false : 'set DATABASE_URL_TEST to run the database tests';

test('the states around a payment', { skip }, async () => {
  process.env.DATABASE_URL = URL;
  process.env.DATABASE_SSL = 'false';
  process.env.JWT_SECRET = process.env.JWT_SECRET || 'test-secret-that-is-long-enough-for-the-check';
  process.env.NODE_ENV = 'test';

  const { runMigrations } = await import('../dist/migrate.js');
  await runMigrations();
  const { q, one, pool } = await import('../dist/db.js');
  const {
    clientCoachPlatformCents,
    platformOwnedCents,
    platformShareCents,
    splitPayment,
    recordPayment,
    refreshClientsCount,
    commission,
  } = await import('../dist/domain.js');

  await q(`truncate api.users cascade`);

  const coach = await one(`insert into api.users (email, password_hash, role, full_name, email_verified_at) values ('c2@test.local','x','coach','Coach 2',now()) returning id`);
  const client = await one(`insert into api.users (email, password_hash, role, full_name, email_verified_at) values ('cl2@test.local','x','client','Client 2',now()) returning id`);
  await q(`insert into api.coaches (user_id, approval_status, commission_percent) values ($1,'approved',25)`, [coach.id]);
  const plan = await one(`insert into api.plans (coach_id, name, price_cents, review_status) values ($1,'Monthly',100000,'approved') returning id`, [coach.id]);
  const sub = await one(`insert into api.subscriptions (client_id, coach_id, plan_id, status) values ($1,$2,$3,'active') returning id`, [client.id, coach.id, plan.id]);

  const rates = await commission();

  // A paid client payment is commissionable at the coach's own 25%.
  await recordPayment({ subscription_id: sub.id, client_id: client.id, coach_id: coach.id, amount_cents: 100000, duration_months: 1 });
  // A refunded one, and a failed one, are the same row with a different state.
  await recordPayment({ subscription_id: sub.id, client_id: client.id, coach_id: coach.id, amount_cents: 100000, status: 'refunded' });
  await recordPayment({ subscription_id: sub.id, client_id: client.id, coach_id: coach.id, amount_cents: 100000, status: 'failed' });
  // Money to the platform, in full.
  await recordPayment({ subscription_id: null, client_id: null, coach_id: coach.id, amount_cents: 240000 });

  const commissionCents = await clientCoachPlatformCents(rates);
  assert.equal(commissionCents, 25000, 'only the paid client payment is shared, at the coach own rate');

  const owned = await platformOwnedCents();
  assert.equal(owned, 240000, 'a refund and a failed attempt are not revenue');

  // The coach's personal rate never reaches the stream that is the platform's.
  assert.equal(platformShareCents('coach_subscription', 100000, rates, 25), 100000, 'coach subscription money is the platform in full');
  assert.equal(platformShareCents('client_platform', 100000, rates, 25), 100000, 'client platform money is the platform in full');
  assert.equal(platformShareCents('client_payment', 100000, rates, 25), 25000, 'client coach money carries the coach rate');
  assert.equal(platformShareCents('client_payment', 100000, rates, null), 10000, 'no coach rate means the admin rate');

  // A split is two integers that add back to the amount, at any rate.
  for (const [amount, pct] of [[999, 33], [1, 50], [100000, 7.5], [0, 25]]) {
    const { platform_cents, net_cents } = splitPayment(amount, pct);
    assert.equal(platform_cents + net_cents, amount, `split of ${amount} at ${pct}% adds back up`);
    assert.ok(Number.isInteger(platform_cents), 'platform share is whole cents');
  }

  // The stored counter follows the rows it counts, not the other way round.
  await q(`update api.coaches set clients_count = 99 where user_id = $1`, [coach.id]);
  await refreshClientsCount(coach.id);
  const counted = await one(`select clients_count from api.coaches where user_id = $1`, [coach.id]);
  assert.equal(counted.clients_count, 1, 'the counter is the count of active subscriptions');

  const durations = await q(`select duration_months from api.payments where duration_months is not null`);
  assert.equal(durations.length, 1, 'how long the money buys is stored with it');

  await pool.end();
});
