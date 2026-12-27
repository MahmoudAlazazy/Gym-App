// The outbox, on a real database.
//
// A job that is written must run, a job that fails must come back with a
// widening delay instead of vanishing, and a job must not run twice.
//
//   DATABASE_URL_TEST=postgresql://postgres@/fitclub_test?host=/tmp/pgdata npm run test:db
import test from 'node:test';
import assert from 'node:assert/strict';

const URL = process.env.DATABASE_URL_TEST;
const skip = URL ? false : 'set DATABASE_URL_TEST to run the database tests';

test('the outbox runs, retries and finishes', { skip }, async (t) => {
  process.env.DATABASE_URL = URL;
  process.env.DATABASE_SSL = 'false';
  process.env.JWT_SECRET = process.env.JWT_SECRET || 'test-secret-that-is-long-enough-for-the-check';
  process.env.NODE_ENV = 'test';

  const { runMigrations } = await import('../dist/migrate.js');
  await runMigrations();
  const { q, one, pool } = await import('../dist/db.js');
  const { enqueue, registerJob, runDueJobs } = await import('../dist/jobs.js');

  await q(`delete from api.jobs`);

  await t.test('a queued job runs once and is marked done', async () => {
    const seen = [];
    registerJob('test.echo', async (payload) => { seen.push(payload.n); });
    await enqueue('test.echo', { n: 1 });
    const ran = await runDueJobs();
    assert.equal(ran, 1);
    assert.deepEqual(seen, [1]);
    const row = await one(`select done_at, attempts from api.jobs where kind = 'test.echo'`);
    assert.ok(row.done_at, 'marked done');
    assert.equal(row.attempts, 1);
    // A second pass finds nothing to do.
    assert.equal(await runDueJobs(), 0);
  });

  await t.test('a failing job is kept and rescheduled, then given up on', async () => {
    let calls = 0;
    registerJob('test.fail', async () => { calls += 1; throw new Error('provider said no'); });
    await enqueue('test.fail', {});
    await runDueJobs();
    let row = await one(`select attempts, done_at, last_error, run_after from api.jobs where kind = 'test.fail'`);
    assert.equal(row.attempts, 1);
    assert.equal(row.done_at, null, 'still pending');
    assert.match(row.last_error, /provider said no/);
    assert.ok(new Date(row.run_after) > new Date(Date.now() + 10_000), 'pushed into the future, not retried immediately');

    // Four more attempts take it to the ceiling.
    for (let i = 0; i < 4; i += 1) {
      await q(`update api.jobs set run_after = now() where kind = 'test.fail'`);
      await runDueJobs();
    }
    row = await one(`select attempts, done_at from api.jobs where kind = 'test.fail'`);
    assert.equal(row.attempts, 5);
    assert.ok(row.done_at, 'it stops after the fifth failure instead of looping for ever');
    assert.equal(calls, 5);
  });

  await t.test('a job scheduled for later is not picked up early', async () => {
    let ran = false;
    registerJob('test.later', async () => { ran = true; });
    await enqueue('test.later', {}, { runAfterSeconds: 60 });
    await runDueJobs();
    assert.equal(ran, false);
    await q(`update api.jobs set run_after = now() where kind = 'test.later'`);
    await runDueJobs();
    assert.equal(ran, true);
  });

  await q(`delete from api.jobs`);
  await pool.end();
});
