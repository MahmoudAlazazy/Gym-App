import { pool, q } from './db';

/**
 * The outbox.
 *
 * A request writes a row and answers; a worker claims the row, runs it, and
 * retries it with a widening delay when it fails. Nothing about an endpoint's
 * answer changes: the work that used to sit between the caller and the response
 * simply finishes afterwards, and a failure is now recorded instead of lost.
 *
 * Claiming is `for update skip locked`, so several API instances can drain the
 * same table without ever running one job twice.
 */

export type JobHandler = (payload: any) => Promise<void>;

const handlers = new Map<string, JobHandler>();

export function registerJob(kind: string, handler: JobHandler): void {
  handlers.set(kind, handler);
}

export async function enqueue(kind: string, payload: Record<string, unknown>, opts: { runAfterSeconds?: number } = {}): Promise<string | null> {
  try {
    const row = await q<{ id: string }>(
      `insert into api.jobs (kind, payload, run_after)
       values ($1, $2, now() + ($3 || ' seconds')::interval) returning id`,
      [kind, JSON.stringify(payload), String(Math.max(0, Math.round(opts.runAfterSeconds ?? 0)))],
    );
    return row[0]?.id ?? null;
  } catch (error: any) {
    // The row is already stored by the time a caller enqueues; losing the
    // delivery must not cost the caller its answer.
    console.error('[jobs] enqueue failed', error?.message || error);
    return null;
  }
}

const MAX_ATTEMPTS = 5;
const LOCK_STALE_MS = 5 * 60_000;

/** Run whatever is due, once. Returns how many jobs ran. */
export async function runDueJobs(limit = 20): Promise<number> {
  const client = await pool.connect();
  let claimed: any[] = [];
  try {
    await client.query('begin');
    // A worker that died mid-job leaves the row locked; take it back after five
    // minutes so one crash does not park a delivery for ever.
    await client.query(
      `update api.jobs set locked_at = null
        where done_at is null and locked_at is not null and locked_at < now() - interval '5 minutes'`,
    );
    const { rows } = await client.query(
      `select id, kind, payload, attempts from api.jobs
        where done_at is null and run_after <= now() and (locked_at is null or locked_at < now() - interval '5 minutes')
        order by run_after asc
        limit $1
        for update skip locked`,
      [limit],
    );
    claimed = rows;
    if (rows.length) {
      await client.query(`update api.jobs set locked_at = now() where id = any($1::uuid[])`, [rows.map((r) => r.id)]);
    }
    await client.query('commit');
  } catch (error) {
    await client.query('rollback').catch(() => undefined);
    throw error;
  } finally {
    client.release();
  }

  for (const job of claimed) {
    const handler = handlers.get(job.kind);
    try {
      if (!handler) throw new Error(`no handler for job kind "${job.kind}"`);
      await handler(job.payload);
      await q(`update api.jobs set done_at = now(), locked_at = null, attempts = attempts + 1 where id = $1`, [job.id]);
    } catch (error: any) {
      const attempts = Number(job.attempts ?? 0) + 1;
      const message = String(error?.message || error).slice(0, 500);
      if (attempts >= MAX_ATTEMPTS) {
        await q(`update api.jobs set done_at = now(), locked_at = null, attempts = $2, last_error = $3 where id = $1`, [job.id, attempts, message]);
        console.error(`[jobs] ${job.kind} gave up after ${attempts} attempts: ${message}`);
      } else {
        // 30s, 2m, 8m, 32m: a provider that is down for a minute costs a retry,
        // not the delivery.
        const delaySeconds = 30 * Math.pow(4, attempts - 1);
        await q(
          `update api.jobs set locked_at = null, attempts = $2, last_error = $3, run_after = now() + ($4 || ' seconds')::interval where id = $1`,
          [job.id, attempts, message, String(delaySeconds)],
        );
        console.error(`[jobs] ${job.kind} failed (attempt ${attempts}), retrying in ${delaySeconds}s: ${message}`);
      }
    }
  }
  return claimed.length;
}

/**
 * Work that has to happen on a cadence rather than because a request asked.
 *
 * The outbox drains whatever is due; this is what puts something in it every so
 * often (a retention sweep, an expiry pass). It is deliberately not a cron in
 * the process: the row is still the unit of work, so two instances that both
 * decide it is time write two rows and `for update skip locked` runs one.
 */
const recurring = new Map<string, { everyMs: number; lastAt: number; payload: Record<string, unknown> }>();

export function registerRecurring(kind: string, everyMinutes: number, payload: Record<string, unknown> = {}): void {
  recurring.set(kind, { everyMs: Math.max(1, everyMinutes) * 60_000, lastAt: 0, payload });
}

async function enqueueRecurring(): Promise<void> {
  const now = Date.now();
  for (const [kind, entry] of recurring) {
    if (now - entry.lastAt < entry.everyMs) continue;
    entry.lastAt = now;
    await enqueue(kind, entry.payload);
  }
}

let timer: NodeJS.Timeout | null = null;
let running = false;

export function startWorker(intervalMs = 5_000): void {
  if (timer) return;
  timer = setInterval(() => {
    if (running) return;
    running = true;
    runDueJobs()
      .then(() => enqueueRecurring())
      .catch((error: any) => console.error('[jobs] worker', error?.message || error))
      .finally(() => {
        running = false;
      });
  }, intervalMs);
  if (typeof timer.unref === 'function') timer.unref();
  console.log('[jobs] worker started');
}

export function stopWorker(): void {
  if (timer) clearInterval(timer);
  timer = null;
}
