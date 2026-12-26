// Retention and expiry, against a real database.
//
// The error log used to be pruned with an unbounded DELETE from a request, and
// a subscription that ran out stayed `active` until somebody read it. Both are
// SQL, so both are tested where SQL actually runs.
import test from 'node:test';
import assert from 'node:assert/strict';

const URL = process.env.DATABASE_URL_TEST;
const skip = URL ? false : 'set DATABASE_URL_TEST to run the database tests';

test('retention moves old rows and expiry runs', { skip }, async (t) => {
  process.env.DATABASE_URL = URL;
  process.env.DATABASE_SSL = 'false';
  process.env.JWT_SECRET = 'test-secret-that-is-long-enough-for-the-check';
  process.env.NODE_ENV = 'test';
  process.env.ERROR_RETENTION_DAYS = '90';

  const { runMigrations } = await import('../dist/migrate.js');
  await runMigrations();
  const { q, pool } = await import('../dist/db.js');
  const { archiveErrorBatch, retentionDryRun } = await import('../dist/retention.js');
  const { expireSubscriptions } = await import('../dist/lifecycle.js');

  await q(`delete from api.error_log_archive`);
  await q(`delete from api.error_log`);

  await q(
    `insert into api.error_log (message, created_at) values
      ('old one', now() - interval '200 days'),
      ('old two', now() - interval '150 days'),
      ('fresh', now())`,
  );

  const dry = await retentionDryRun();
  assert.equal(dry.errors, 2, 'the dry run counts what a sweep would move');

  const moved = await archiveErrorBatch(10);
  assert.equal(moved, 2, 'both old rows moved');

  const hot = await q(`select message from api.error_log order by message`);
  assert.deepEqual(hot.map((r) => r.message), ['fresh'], 'the recent row stays in the hot table');

  const archived = await q(`select message from api.error_log_archive order by message`);
  assert.deepEqual(archived.map((r) => r.message), ['old one', 'old two'], 'old rows are kept, not destroyed');

  // The sweep must not touch money or subscriptions.
  const subsBefore = await q(`select count(*)::int as n from api.subscriptions`);
  await archiveErrorBatch(10);
  const subsAfter = await q(`select count(*)::int as n from api.subscriptions`);
  assert.equal(subsBefore[0].n, subsAfter[0].n, 'subscriptions are out of scope');

  const expired = await expireSubscriptions();
  assert.ok(Array.isArray(expired), 'the expiry pass runs against the real schema');

  await pool.end();
});
