import { q } from './db';

/**
 * The server's own faults, written down.
 *
 * A response already carries a request id. Until now that id led nowhere: the
 * stack went to stdout, which nobody reads after the fact. Every unhandled
 * fault is now one row, so "it broke at 14:32" can be answered with the actual
 * stack, the route and, when there was one, the account.
 *
 * Writing a row must never be the thing that breaks a request, so every failure
 * in here is swallowed and logged.
 */

const RETENTION_DAYS = Math.max(1, Number(process.env.ERROR_RETENTION_DAYS || 30));
let lastPrune = 0;

export interface ErrorRecord {
  message: string;
  stack?: string | null;
  method?: string | null;
  route?: string | null;
  status?: number | null;
  requestId?: string | null;
  userId?: string | null;
  source?: 'request' | 'process';
}

/** At most once an hour, and never on the request's critical path. */
function pruneOld(): void {
  const now = Date.now();
  if (now - lastPrune < 60 * 60_000) return;
  lastPrune = now;
  void q(`delete from api.error_log where created_at < now() - ($1 || ' days')::interval`, [String(RETENTION_DAYS)]).catch(
    (error: any) => console.error('[errors] prune failed', error?.message || error),
  );
}

export function logError(record: ErrorRecord): void {
  pruneOld();
  const message = String(record.message ?? 'unknown error').slice(0, 2000);
  const stack = record.stack ? String(record.stack).slice(0, 8000) : null;
  void q(
    `insert into api.error_log (message, stack, method, route, status, request_id, user_id, source)
     values ($1,$2,$3,$4,$5,$6,$7,$8)`,
    [
      message,
      stack,
      record.method ?? null,
      record.route ? String(record.route).slice(0, 300) : null,
      record.status ?? null,
      record.requestId ?? null,
      record.userId ?? null,
      record.source ?? 'request',
    ],
  ).catch((error: any) => console.error('[errors] could not record', error?.message || error));
}
