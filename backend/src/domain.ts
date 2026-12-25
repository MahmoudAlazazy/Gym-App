import { one, q } from './db';
import { ApiError, forbidden, notFound } from './util';

export type CommissionBasis = 'coach_subscription' | 'client_payment' | 'both';

export async function commission(): Promise<{
  coach_subscription_percent: number;
  client_payment_percent: number;
  basis: CommissionBasis | null;
}> {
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

export async function recordPayment(opts: {
  subscription_id: string;
  client_id: string;
  coach_id: string;
  amount_cents: number;
  currency?: string;
  status?: 'pending' | 'paid' | 'failed' | 'refunded';
  method?: string | null;
  reference?: string | null;
  raw?: any;
}) {
  return one<any>(
    `insert into api.payments (subscription_id, client_id, coach_id, amount_cents, currency, status, method, reference, raw)
     values ($1,$2,$3,$4,$5,$6,$7,$8,$9) returning *`,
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
    ],
  );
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
