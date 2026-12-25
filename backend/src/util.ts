import crypto from 'crypto';

export class ApiError extends Error {
  status: number;
  code: string;
  details?: unknown;
  constructor(status: number, code: string, message: string, details?: unknown) {
    super(message);
    this.status = status;
    this.code = code;
    this.details = details;
  }
}

export const badRequest = (message: string, details?: unknown) =>
  new ApiError(400, 'bad_request', message, details);
export const unauthorized = (message = 'Missing or invalid access token') =>
  new ApiError(401, 'unauthorized', message);
export const forbidden = (message: string, code = 'forbidden') => new ApiError(403, code, message);
export const notFound = (message = 'Not found') => new ApiError(404, 'not_found', message);
export const conflict = (message: string, code = 'conflict') => new ApiError(409, code, message);

export function sha256(value: string): string {
  return crypto.createHash('sha256').update(value).digest('hex');
}

export function randomCode(digits = 6): string {
  const max = 10 ** digits;
  return String(crypto.randomInt(0, max)).padStart(digits, '0');
}

export function randomToken(bytes = 32): string {
  return crypto.randomBytes(bytes).toString('hex');
}

export function addMinutes(minutes: number): Date {
  return new Date(Date.now() + minutes * 60_000);
}
export function addDays(days: number): Date {
  return new Date(Date.now() + days * 86_400_000);
}

export function pagination(query: Record<string, unknown>): { page: number; limit: number; offset: number } {
  const page = Math.max(1, Number(query.page ?? 1) || 1);
  const limit = Math.min(100, Math.max(1, Number(query.limit ?? 20) || 20));
  return { page, limit, offset: (page - 1) * limit };
}

export function list<T>(items: T[], total: number, page: number, limit: number) {
  return { items, page, limit, total, has_more: page * limit < total };
}

/**
 * Today on the club's own calendar, not on UTC.
 *
 * `toISOString()` answers the UTC date, so between midnight and 02:00 in Cairo
 * every date column (a meal, an assignment) was written as the day before while
 * the water counter used Africa/Cairo and said today. One day, one definition.
 */
/** The club's calendar date for one instant. Exported so the rule can be tested
 *  at a chosen time instead of only at whatever time the suite happens to run. */
export function dateInCairo(at: Date = new Date()): string {
  return new Intl.DateTimeFormat('en-CA', {
    timeZone: 'Africa/Cairo',
    year: 'numeric',
    month: '2-digit',
    day: '2-digit',
  }).format(at);
}

export function today(): string {
  return dateInCairo(new Date());
}

export function maskEmail(email: string): string {
  const [name, domain] = email.split('@');
  if (!domain) return email;
  const head = name.slice(0, 2);
  return `${head}${'*'.repeat(Math.max(1, name.length - 2))}@${domain}`;
}

/* ---------------- idempotency ---------------- */

export async function idempotent<T>(opts: {
  key: string | undefined;
  route: string;
  userId: string | null;
  run: () => Promise<T>;
}): Promise<T> {
  const { key, route, userId, run } = opts;
  if (!key) return run();
  // An anonymous write has no account to scope a stored response to, and a
  // registration response carries a token pair: two callers who happen to send
  // the same key would share one session. So an anonymous route never reads or
  // writes the store; it runs every time and lets its own unique index decide.
  if (userId === null) return run();
  const { one, q } = await import('./db');
  // Scoped to the caller: an idempotency key is a client-chosen string, and the
  // stored response can contain a token pair. Looking it up by key and route
  // alone would let anyone who guesses a key replay another account's answer.
  const existing = await one<{ response: any }>(
    `select response from api.idempotency
      where key = $1 and route = $2 and user_id is not distinct from $3
        and created_at > now() - interval '24 hours'`,
    [key, route, userId],
  );
  if (existing) return existing.response as T;
  const result = await run();
  await q(`insert into api.idempotency (key, route, user_id, response) values ($1,$2,$3,$4) on conflict (key, route) do nothing`, [
    key,
    route,
    userId,
    JSON.stringify(result),
  ]);
  return result;
}

/* ---------------- audit trail ---------------- */

export async function audit(opts: {
  actorId: string | null;
  actorEmail?: string | null;
  action: string;
  entity: string;
  entityId?: string | null;
  details?: unknown;
  ip?: string | null;
}): Promise<void> {
  const { q } = await import('./db');
  await q(
    `insert into api.audit_log (actor_id, actor_email, action, entity, entity_id, details, ip)
     values ($1,$2,$3,$4,$5,$6,$7)`,
    [
      opts.actorId,
      opts.actorEmail ?? null,
      opts.action,
      opts.entity,
      opts.entityId ?? null,
      opts.details ? JSON.stringify(opts.details) : null,
      opts.ip ?? null,
    ],
  );
}

export function requestKey(headers: Record<string, any>): string | undefined {
  const raw = headers['idempotency-key'] ?? headers['x-idempotency-key'];
  const value = Array.isArray(raw) ? raw[0] : raw;
  return typeof value === 'string' && value.trim() ? value.trim().slice(0, 200) : undefined;
}
