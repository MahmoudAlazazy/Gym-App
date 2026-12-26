// The shared limiter, against a real database.
//
// The counter used to live in a Map inside one process. This proves the shared
// row counts across callers, refuses past the budget, starts a new window after
// it expires, and is swept.
import test from 'node:test';
import assert from 'node:assert/strict';

const URL = process.env.DATABASE_URL_TEST;
const skip = URL ? false : 'set DATABASE_URL_TEST to run the database tests';

test('the shared limiter counts across callers', { skip }, async () => {
  process.env.DATABASE_URL = URL;
  process.env.DATABASE_SSL = 'false';
  process.env.JWT_SECRET = 'test-secret-that-is-long-enough-for-the-check';
  process.env.NODE_ENV = 'test';

  const { runMigrations } = await import('../dist/migrate.js');
  await runMigrations();
  const { q, pool } = await import('../dist/db.js');
  const { rateLimit, sweepRateLimits } = await import('../dist/ratelimit.js');

  await q(`delete from api.rate_limits`);

  // Two hits inside a budget of two pass; the third is refused.
  await rateLimit('test:policy', 2, 60_000);
  await rateLimit('test:policy', 2, 60_000);
  await assert.rejects(() => rateLimit('test:policy', 2, 60_000), (err) => err.status === 429);

  const rows = await q(`select count from api.rate_limits where key = 'test:policy'`);
  assert.equal(rows[0].count, 3, 'every caller incremented the same row');

  // A different subject has its own budget.
  await rateLimit('test:other', 1, 60_000);

  // An expired window starts again instead of staying closed.
  await q(`update api.rate_limits set reset_at = now() - interval '1 second' where key = 'test:policy'`);
  await rateLimit('test:policy', 2, 60_000);
  const after = await q(`select count from api.rate_limits where key = 'test:policy'`);
  assert.equal(after[0].count, 1, 'the window restarted');

  // The sweep removes only what is long expired.
  await q(`update api.rate_limits set reset_at = now() - interval '2 hours' where key = 'test:other'`);
  const swept = await sweepRateLimits();
  assert.ok(swept >= 1, 'the expired row was swept');

  await pool.end();
});
