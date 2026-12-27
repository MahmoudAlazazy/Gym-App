import { pool } from './db';
import { cacheStats } from './cache';

/**
 * The numbers a monitor reads.
 *
 * Until now the only signal this service produced was a log line per request
 * and a row in `api.error_log` when something threw. Both are for reading after
 * the fact. This exposes the same traffic as counters and a latency histogram
 * in the Prometheus text format, so an uptime checker or a dashboard can see a
 * failing deploy without a person watching logs.
 *
 * Served only when METRICS_TOKEN is set: the numbers describe traffic and
 * infrastructure, and an unauthenticated endpoint on the public internet would
 * hand that to anyone who asks. With no token the route answers 404, which is
 * also what an unmounted route answers.
 */

const MAX_PATHS = 200;
const BUCKETS_MS = [5, 10, 25, 50, 100, 250, 500, 1000, 2500, 5000, 10000];

const byStatus = new Map<string, number>();
const byPath = new Map<string, number>();
const histogram = new Array<number>(BUCKETS_MS.length + 1).fill(0);
let requests = 0;
let durationSumMs = 0;
const startedAt = Date.now();

/** The route template, not the raw URL: an id in a path must not become a series. */
function labelFor(path: string): string {
  const cleaned = path
    .replace(/\/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}/gi, '/:id')
    .replace(/\/\d+/g, '/:n')
    .replace(/\/[A-Za-z0-9_-]{16,}/g, '/:id');
  return cleaned.length > 120 ? cleaned.slice(0, 120) : cleaned;
}

export function observe(method: string, path: string, status: number, ms: number): void {
  requests += 1;
  durationSumMs += ms;
  const statusKey = `${method}|${Math.floor(status / 100)}xx`;
  byStatus.set(statusKey, (byStatus.get(statusKey) ?? 0) + 1);
  const pathKey = `${method} ${labelFor(path)}`;
  if (byPath.has(pathKey) || byPath.size < MAX_PATHS) {
    byPath.set(pathKey, (byPath.get(pathKey) ?? 0) + 1);
  }
  let placed = false;
  for (let i = 0; i < BUCKETS_MS.length; i += 1) {
    if (ms <= BUCKETS_MS[i]) {
      histogram[i] += 1;
      placed = true;
    } else if (placed) {
      histogram[i] += 1;
    }
  }
  histogram[BUCKETS_MS.length] += 1;
}

async function dbGauge(): Promise<{ up: number; jobsPending: number; clients: number }> {
  try {
    const res = await pool.query(
      `select
         (select count(*)::int from api.jobs where done_at is null) as jobs_pending`,
    );
    const row: any = res.rows[0] ?? {};
    return { up: 1, jobsPending: Number(row.jobs_pending ?? 0), clients: Number(pool.totalCount ?? 0) };
  } catch {
    return { up: 0, jobsPending: -1, clients: Number(pool.totalCount ?? 0) };
  }
}

/** The body Prometheus scrapes. */
export async function renderMetrics(): Promise<string> {
  const db = await dbGauge();
  const cache = cacheStats();
  const lines: string[] = [];
  const add = (line: string) => lines.push(line);

  add('# HELP fitclub_up 1 when the process is serving.');
  add('# TYPE fitclub_up gauge');
  add('fitclub_up 1');
  add('# HELP fitclub_uptime_seconds Seconds since this process started.');
  add('# TYPE fitclub_uptime_seconds gauge');
  add(`fitclub_uptime_seconds ${Math.floor((Date.now() - startedAt) / 1000)}`);
  add('# HELP fitclub_db_up 1 when the last query against Postgres succeeded.');
  add('# TYPE fitclub_db_up gauge');
  add(`fitclub_db_up ${db.up}`);
  add('# HELP fitclub_jobs_pending Rows in the outbox that have not finished.');
  add('# TYPE fitclub_jobs_pending gauge');
  add(`fitclub_jobs_pending ${db.jobsPending}`);
  add('# HELP fitclub_db_pool_clients Open connections in this process.');
  add('# TYPE fitclub_db_pool_clients gauge');
  add(`fitclub_db_pool_clients ${db.clients}`);
  add('# HELP fitclub_cache_entries Live entries in the read cache.');
  add('# TYPE fitclub_cache_entries gauge');
  add(`fitclub_cache_entries ${cache.entries}`);
  add('# HELP fitclub_cache_hits_total Reads answered from the cache.');
  add('# TYPE fitclub_cache_hits_total counter');
  add(`fitclub_cache_hits_total ${cache.hits}`);
  add('# HELP fitclub_cache_misses_total Reads that had to load.');
  add('# TYPE fitclub_cache_misses_total counter');
  add(`fitclub_cache_misses_total ${cache.misses}`);

  add('# HELP fitclub_http_requests_total Requests answered, by method and status class.');
  add('# TYPE fitclub_http_requests_total counter');
  for (const [key, value] of byStatus) {
    const [method, status] = key.split('|');
    add(`fitclub_http_requests_total{method="${method}",status="${status}"} ${value}`);
  }
  add('# HELP fitclub_http_request_duration_seconds Request latency.');
  add('# TYPE fitclub_http_request_duration_seconds histogram');
  for (let i = 0; i < BUCKETS_MS.length; i += 1) {
    add(`fitclub_http_request_duration_seconds_bucket{le="${BUCKETS_MS[i] / 1000}"} ${histogram[i]}`);
  }
  add(`fitclub_http_request_duration_seconds_bucket{le="+Inf"} ${histogram[BUCKETS_MS.length]}`);
  add(`fitclub_http_request_duration_seconds_sum ${(durationSumMs / 1000).toFixed(3)}`);
  add(`fitclub_http_request_duration_seconds_count ${requests}`);

  add('# HELP fitclub_http_route_requests_total Requests by route template.');
  add('# TYPE fitclub_http_route_requests_total counter');
  for (const [key, value] of byPath) {
    const [method, path] = key.split(' ');
    add(`fitclub_http_route_requests_total{method="${method}",path="${path}"} ${value}`);
  }
  return `${lines.join('\n')}\n`;
}

/** Test seam. */
export function resetMetrics(): void {
  byStatus.clear();
  byPath.clear();
  histogram.fill(0);
  requests = 0;
  durationSumMs = 0;
}
