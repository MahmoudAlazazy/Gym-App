import { one, q } from './db';
import { ApiError } from './util';
import { recordPayment } from './domain';

/**
 * The client's own plan, and the free trial that comes before it.
 *
 * A client who has no coach is not paying a coach, so he pays the platform for
 * his own plan. Before he does, he gets one trial: it starts the first time the
 * app asks about his access, it is counted from a number of days the admin sets,
 * and it starts once per client for good.
 *
 * The trial is enforced here, on the server, not on a screen. Browsing coaches
 * and subscribing stay open while access is closed: a client who cannot use the
 * app must still be able to buy his way back in.
 */

export const DEFAULT_TRIAL_DAYS = 14;

/** How long a trial lasts. The admin's number, never a constant in a screen. */
export async function trialDays(): Promise<number> {
  const row = await one<{ value: unknown }>(`select value from api.settings where key = 'client_trial_days'`);
  const value = row?.value as { days?: unknown } | number | null | undefined;
  const raw = typeof value === 'object' && value !== null ? value.days : value;
  const days = Number(raw);
  if (!Number.isFinite(days) || days <= 0) return DEFAULT_TRIAL_DAYS;
  return Math.min(365, Math.round(days));
}

export interface TrialState {
  startedAt: string;
  endsAt: string;
  /** Whole days left, rounded up: the last day reads "1", not "0". */
  daysLeft: number;
  active: boolean;
}

export interface PlanSubscriptionState {
  id: string;
  planId: string;
  planName: string;
  status: string;
  startedAt: string;
  currentPeriodEnd: string;
  active: boolean;
}

export interface ClientAccess {
  /** A coach holds this client: the club's plan rules do not apply to him. */
  hasCoach: boolean;
  hasPlan: boolean;
  trial: TrialState | null;
  subscription: PlanSubscriptionState | null;
  /** True when the app's content is closed until he subscribes. */
  requiresPlan: boolean;
  allowed: boolean;
  trialDays: number;
}

const DAY_MS = 86_400_000;

function trialState(row: { started_at: string; ends_at: string } | undefined): TrialState | null {
  if (!row) return null;
  const ends = new Date(row.ends_at).getTime();
  const daysLeft = Math.max(0, Math.ceil((ends - Date.now()) / DAY_MS));
  return { startedAt: row.started_at, endsAt: row.ends_at, daysLeft, active: ends > Date.now() };
}

/** Everything the app needs to know about what this client may do right now. */
export async function clientAccess(clientId: string): Promise<ClientAccess> {
  const coach = await one<{ id: string }>(
    `select id from api.subscriptions
      where client_id = $1 and status in ('active','pending','past_due') limit 1`,
    [clientId],
  );
  const plan = await one<any>(
    `select s.id, s.plan_id, s.status, s.started_at, s.current_period_end, p.name as plan_name
       from api.client_platform_subscriptions s join api.plans p on p.id = s.plan_id
      where s.client_id = $1 and s.status = 'active' and s.current_period_end > now()
      order by s.current_period_end desc limit 1`,
    [clientId],
  );
  const days = await trialDays();
  const hasCoach = Boolean(coach);
  const hasPlan = Boolean(plan);

  let trialRow = (
    await q<{ started_at: string; ends_at: string }>(
      `select started_at, ends_at from api.client_trials where client_id = $1`,
      [clientId],
    )
  )[0];

  // The trial starts the first time it is needed, and only for a client with no
  // coach and no plan. on conflict do nothing keeps it to one row per client for
  // good: a second visit never restarts it.
  if (!trialRow && !hasCoach && !hasPlan) {
    trialRow = (
      await q<{ started_at: string; ends_at: string }>(
        `insert into api.client_trials (client_id, started_at, ends_at)
         values ($1, now(), now() + ($2 || ' days')::interval)
         on conflict (client_id) do nothing
         returning started_at, ends_at`,
        [clientId, String(days)],
      )
    )[0];
    if (!trialRow) {
      trialRow = (
        await q<{ started_at: string; ends_at: string }>(
          `select started_at, ends_at from api.client_trials where client_id = $1`,
          [clientId],
        )
      )[0];
    }
  }

  const trial = trialState(trialRow);
  const allowed = hasCoach || hasPlan || Boolean(trial?.active);
  return {
    hasCoach,
    hasPlan,
    trial,
    subscription: plan
      ? {
          id: plan.id,
          planId: plan.plan_id,
          planName: plan.plan_name,
          status: plan.status,
          startedAt: plan.started_at,
          currentPeriodEnd: plan.current_period_end,
          active: true,
        }
      : null,
    requiresPlan: !allowed,
    allowed,
    trialDays: days,
  };
}

/** The plans the platform itself sells. */
export async function platformPlans(): Promise<any[]> {
  return q<any>(
    `select id, name, name_ar, description, price_cents, currency, interval_months, sessions_per_month,
            features, features_ar, sort_order
       from api.plans
      where audience = 'client' and is_active = true and coalesce(review_status, 'approved') = 'approved'
      order by sort_order, price_cents`,
  );
}

/**
 * Close the content, not the door.
 *
 * Called for every client endpoint that serves the club's own material. The
 * paths that let him browse coaches and buy a plan are left open on purpose.
 */
export async function assertClientAccess(clientId: string): Promise<void> {
  const access = await clientAccess(clientId);
  if (access.allowed) return;
  throw new ApiError(403, 'plan_required', 'Your free trial has ended. Subscribe to a plan to keep using the app.', {
    requires_plan: true,
    trial_ended_at: access.trial?.endsAt ?? null,
    plans_path: '/api/client/plan',
  });
}

/** A client subscribes to the platform's own plan, and the money is recorded. */
export async function subscribeToPlatformPlan(clientId: string, planId: string) {
  const plan = await one<any>(
    `select id, name, price_cents, currency, interval_months from api.plans
      where id = $1 and audience = 'client' and is_active = true`,
    [planId],
  );
  if (!plan) throw new ApiError(404, 'plan_not_found', 'That plan is not one the platform sells.');
  const existing = await one<{ id: string }>(
    `select id from api.client_platform_subscriptions
      where client_id = $1 and status = 'active' and current_period_end > now() limit 1`,
    [clientId],
  );
  if (existing) throw new ApiError(409, 'already_subscribed', 'This client already has an active plan.');

  // One act: the money, then the subscription that points at it. A subscription
  // without its payment would be access nobody paid for.
  const payment = await recordPayment({
    subscription_id: null,
    client_id: clientId,
    coach_id: null,
    amount_cents: Number(plan.price_cents),
    currency: plan.currency ?? 'EGP',
    status: 'paid',
    method: 'app',
    reference: `client_plan:${plan.id}`,
    kind: 'client_platform',
  });
  const sub = await one<any>(
    `insert into api.client_platform_subscriptions (client_id, plan_id, status, started_at, current_period_end, payment_id)
     values ($1, $2, 'active', now(), now() + ($3 || ' months')::interval, $4)
     returning id, plan_id, status, started_at, current_period_end`,
    [clientId, plan.id, String(Number(plan.interval_months) || 1), payment.id],
  );
  // The trial is over the moment he subscribes; the row stays as the record.
  await q(
    `update api.client_trials set ended_at = coalesce(ended_at, now()), ended_reason = coalesce(ended_reason, 'subscribed')
      where client_id = $1`,
    [clientId],
  );
  return { payment, subscription: sub, plan };
}

/**
 * Where money is sent, as a list the admin keeps.
 *
 * A list rather than three columns: a fourth destination is a row the admin adds
 * from the console, not a deploy. The number is data in the database, never a
 * constant in the app or in this repository.
 */
export interface PaymentDestination {
  kind: string;
  label: string;
  value: string;
}

export async function paymentDestinations(): Promise<PaymentDestination[]> {
  const row = await one<{ value: unknown }>(`select value from api.settings where key = 'payment_destinations'`);
  const raw = (row?.value ?? []) as unknown;
  const list = Array.isArray(raw) ? raw : ((raw as { items?: unknown[] })?.items ?? []);
  return (list as any[])
    .filter((item) => item && typeof item.value === 'string' && item.value.trim() !== '')
    .map((item) => ({
      kind: String(item.kind ?? 'other'),
      label: String(item.label ?? item.kind ?? ''),
      value: String(item.value).trim(),
    }));
}
