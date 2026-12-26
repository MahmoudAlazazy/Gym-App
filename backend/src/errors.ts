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

/*
 * Pruning used to happen here: an unbounded DELETE fired from a request, on a
 * table that is also a record of what went wrong. It now runs as a batched job
 * that moves rows into api.error_log_archive instead of destroying them (see
 * src/retention.ts). Writing an error stays a write.
 */

export function logError(record: ErrorRecord): void {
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
