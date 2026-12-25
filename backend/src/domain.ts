import { one, q } from './db';
import { ApiError, forbidden, notFound } from './util';

export type CommissionBasis = 'coach_subscription' | 'client_payment' | 'both';

export async function commission(): Promise<CommissionRates> {
  const row = await one<{ value: any }>(`select value from api.settings where key = 'commission'`);
  const v = row?.value ?? {};
  // The basis is which kind of money the platform takes its cut from. It is
  // stored with the rates and null until an admin picks one, so nothing is
  // deducted on a guess.
  const basis: CommissionBasis | null =
    v.basis === 'coach_subscription' || v.basis === 'client_payment' || v.basis === 'both' ? v.basis : null;
  return {
    coach_subscription_percent: Number(v.coach_subscription_percent ?? 10),
    client_payment_percent: Number(v.client_payment_percent ?? 10),
    basis,
  };
}

/**
 * The coach a client is actually entitled to right now.
 *
 * `status = 'active'` alone was not enough: nothing moves a subscription to
 * `expired` when its paid period runs out, so a member kept coach access for
 * ever after the first payment. A row with a period end in the past no longer
 * counts. A null period end (an admin-approved arrangement with no end date)
 * still does.
 */
export async function myCoachId(clientId: string): Promise<string | null> {
  const row = await one<{ coach_id: string }>(
    `select coach_id from api.subscriptions
      where client_id = $1 and status = 'active'
        and (current_period_end is null or current_period_end > now())
      order by created_at desc limit 1`,
    [clientId],
  );
  return row?.coach_id ?? null;
}

export async function assertCoachOwnsClient(coachId: string, clientId: string): Promise<void> {
  const row = await one<{ id: string }>(
    `select id from api.subscriptions
      where coach_id = $1 and client_id = $2 and status in ('active','past_due')
        and (current_period_end is null or current_period_end > now())
      order by created_at desc limit 1`,
    [coachId, clientId],
  );
  if (!row) throw forbidden('That client is not on your active roster.', 'not_your_client');
}

export async function coachPlanOwned(coachId: string, planId: string): Promise<any> {
  const row = await one<any>(`select * from api.plans where id = $1 and coach_id = $2`, [planId, coachId]);
  if (!row) throw notFound('No such plan for this coach');
  return row;
}

export async function workoutOwned(coachId: string, workoutId: string): Promise<any> {
  const row = await one<any>(
    `select * from api.workouts where id = $1 and coach_id = $2 and archived_at is null`,
    [workoutId, coachId],
  );
  if (!row) throw notFound('No such workout for this coach');
  return row;
}

export async function clientOfCoach(coachId: string, clientId: string): Promise<any> {
  await assertCoachOwnsClient(coachId, clientId);
  const row = await one<any>(
    `select u.id, u.email, u.full_name, u.phone, u.avatar_url, s.status as subscription_status, s.current_period_end
       from api.users u
       left join api.subscriptions s on s.client_id = u.id and s.coach_id = $1 and s.status in ('active','past_due')
      where u.id = $2`,
    [coachId, clientId],
  );
  if (!row) throw notFound('No such client');
  return row;
}

/** The two kinds of money the platform sees: what a client pays a coach, and
 *  what a coach pays the platform for his own subscription. They carry separate
 *  rates and are counted apart. */
export type PaymentKind = 'client_payment' | 'coach_subscription' | 'client_platform';

export async function recordPayment(opts: {
  subscription_id: string | null;
  client_id: string | null;
  coach_id: string | null;
  amount_cents: number;
  currency?: string;
  status?: 'pending' | 'paid' | 'failed' | 'refunded';
  method?: string | null;
  reference?: string | null;
  raw?: any;
  /** Derived from the row when left out: money with a client on it is a client
   *  payment, money without one is a coach paying the platform. */
  kind?: PaymentKind;
  /** How long the money buys, when whoever recorded it said. */
  duration_months?: number | null;
}) {
  const kind: PaymentKind =
    opts.kind ?? (opts.coach_id ? (opts.client_id ? 'client_payment' : 'coach_subscription') : 'client_platform');
  return one<any>(
    `insert into api.payments (subscription_id, client_id, coach_id, amount_cents, currency, status, method, reference, raw, kind, duration_months)
     values ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11) returning *`,
    [
      opts.subscription_id,
      opts.client_id,
      opts.coach_id,
      opts.amount_cents,
      opts.currency ?? 'EGP',
      opts.status ?? 'paid',
      opts.method ?? null,
      opts.reference ?? null,
      opts.raw ? JSON.stringify(opts.raw) : null,
      kind,
      opts.duration_months ?? null,
    ],
  );
}

export type CommissionRates = {
  coach_subscription_percent: number;
  client_payment_percent: number;
  basis: CommissionBasis | null;
};

/**
 * The three streams, and who the money belongs to.
 *
 * The owner's model, in his words: a coach pays the platform a subscription to
 * be accepted and to use the app - that amount is the platform's in full, it is
 * not a commission. When a client subscribes to a coach, the platform takes a
 * percentage of that subscription, and that percentage is the rate the console
 * calls the coach-subscription rate. A client with no coach pays the platform
 * his own subscription, which is the platform's in full too.
 *
 * So exactly one stream is commissionable. The other two are revenue, not a
 * share, and nothing is deducted from them.
 */
export const COACH_PLATFORM = 'coach_subscription' as const; // coach -> platform
export const CLIENT_COACH = 'client_payment' as const; // client -> coach
export const CLIENT_PLATFORM = 'client_platform' as const; // client -> platform

/** The commission rate for one coach: his own if the admin set one, else the admin's. */
export function commissionPercent(rates: CommissionRates, coachPercent?: number | null): number {
  const own = coachPercent === null || coachPercent === undefined ? null : Number(coachPercent);
  if (own !== null && !Number.isNaN(own)) return own;
  // The console's "coach subscription" rate is the commission on a client's
  // subscription to a coach. The second stored rate stays in settings and is not
  // applied to anything in this model; the report says so plainly.
  return Number(rates.coach_subscription_percent);
}

/** One payment cut into the platform's share and the coach's. */
export function splitPayment(amount_cents: number, percent: number) {
  const platform_cents = Math.round((amount_cents * Number(percent)) / 100);
  return { platform_cents, net_cents: amount_cents - platform_cents };
}

/** What the platform keeps from one payment row. */
export function platformShareCents(kind: string, amount_cents: number, rates: CommissionRates, coachPercent?: number | null) {
  // Money paid to the platform is the platform's. Only money paid to a coach is
  // shared, and only that stream carries a commission.
  if (kind === COACH_PLATFORM || kind === CLIENT_PLATFORM) return amount_cents;
  return splitPayment(amount_cents, commissionPercent(rates, coachPercent)).platform_cents;
}

/** Platform cents from the client -> coach stream, each coach at his own rate. */
export async function clientCoachPlatformCents(rates: CommissionRates): Promise<number> {
  const rows = await q<{ pct: string; cents: string }>(
    `select coalesce(c.commission_percent, $1::numeric)::text as pct, coalesce(sum(p.amount_cents), 0)::text as cents
       from api.payments p left join api.coaches c on c.user_id = p.coach_id
      where p.status = 'paid' and p.kind = 'client_payment'
      group by 1`,
    [rates.coach_subscription_percent],
  );
  return rows.reduce((sum, r) => sum + splitPayment(Number(r.cents), Number(r.pct)).platform_cents, 0);
}

/** Platform cents from the two streams that are the platform's in full. */
export async function platformOwnedCents(): Promise<number> {
  const row = await one<{ cents: string }>(
    `select coalesce(sum(amount_cents), 0)::text as cents
       from api.payments where status = 'paid' and kind in ('coach_subscription','client_platform')`,
  );
  return Number(row?.cents ?? 0);
}

/** Keep coaches.clients_count in step with the rows it counts. */
export async function refreshClientsCount(coachId: string): Promise<void> {
  await q(
    `update api.coaches set clients_count = (select count(*) from api.subscriptions where coach_id = $1 and status = 'active') where user_id = $1`,
    [coachId],
  );
}

export async function addMonths(date: Date, months: number): Promise<Date> {
  const d = new Date(date.getTime());
  d.setMonth(d.getMonth() + months);
  return d;
}
