import { q } from './db';
import { registerJob } from './jobs';

/**
 * Retention: old history leaves the hot table, it is not thrown away.
 *
 * `error_log` used to be pruned by an unbounded DELETE fired on every write,
 * and `chat_messages` was never pruned at all. Both are records: a fault that
 * happened in March is still the answer to a question someone asks in June, and
 * a chat is the client's own history. So a batch moves rows older than the
 * window into an archive table, in one statement, with a limit, and the job
 * that does it can be retried.
 *
 * Nothing that holds money, a subscription or an audit trail is in scope.
 */

const CHAT_DAYS = Math.max(30, Number(process.env.CHAT_RETENTION_DAYS || 365));
const ERROR_DAYS = Math.max(7, Number(process.env.ERROR_RETENTION_DAYS || 90));
const BATCH = Math.max(1, Math.min(2000, Number(process.env.RETENTION_BATCH || 500)));

export interface RetentionWindow {
  chat_days: number;
  error_days: number;
  batch: number;
}

export function retentionWindow(): RetentionWindow {
  return { chat_days: CHAT_DAYS, error_days: ERROR_DAYS, batch: BATCH };
}

/** Move one batch of chat rows older than the window. Returns how many moved. */
export async function archiveChatBatch(limit = BATCH): Promise<number> {
  const moved = await q<{ id: string }>(
    `with old as (
       select id from api.chat_messages
        where created_at < now() - ($1 || ' days')::interval
        order by created_at asc
        limit $2
     ), gone as (
       delete from api.chat_messages c
        using old
        where c.id = old.id
        returning c.*
     )
     insert into api.chat_messages_archive select * from gone
     returning id`,
    [String(CHAT_DAYS), limit],
  );
  return moved.length;
}

/** Move one batch of error rows older than the window. Returns how many moved. */
export async function archiveErrorBatch(limit = BATCH): Promise<number> {
  const moved = await q<{ id: string }>(
    `with old as (
       select id from api.error_log
        where created_at < now() - ($1 || ' days')::interval
        order by created_at asc
        limit $2
     ), gone as (
       delete from api.error_log e
        using old
        where e.id = old.id
        returning e.*
     )
     insert into api.error_log_archive select * from gone
     returning id`,
    [String(ERROR_DAYS), limit],
  );
  return moved.length;
}

/**
 * What a sweep would move, without moving anything.
 *
 * The dry run is the check before the first real one: it answers the same
 * question with a count, so nobody discovers the cutoff was wrong by watching
 * rows disappear.
 */
export async function retentionDryRun(): Promise<{ chat: number; errors: number; window: RetentionWindow }> {
  const chat = await q<{ n: string }>(
    `select count(*)::text as n from api.chat_messages where created_at < now() - ($1 || ' days')::interval`,
    [String(CHAT_DAYS)],
  );
  const errors = await q<{ n: string }>(
    `select count(*)::text as n from api.error_log where created_at < now() - ($1 || ' days')::interval`,
    [String(ERROR_DAYS)],
  );
  return {
    chat: Number(chat[0]?.n ?? 0),
    errors: Number(errors[0]?.n ?? 0),
    window: retentionWindow(),
  };
}

/** Drain in batches; a single sweep never runs an unbounded delete. */
async function drain(fn: (limit: number) => Promise<number>, maxBatches = 40): Promise<number> {
  let total = 0;
  for (let i = 0; i < maxBatches; i += 1) {
    const moved = await fn(BATCH);
    total += moved;
    if (moved < BATCH) break;
  }
  return total;
}

registerJob('retention.chat', async () => {
  await drain(archiveChatBatch);
});

registerJob('retention.errors', async () => {
  await drain(archiveErrorBatch);
});
