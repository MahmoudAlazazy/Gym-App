import type { PaymentStatus, SubscriptionStatus } from '../lib/database.types';
import { supabase } from '../lib/supabase';

export const MONEY_PAGE_SIZE = 20;
// The payments list pages five at a time: a longer page makes the screen taller
// than a printed page can hold, and the totals above it already carry the count.
export const PAYMENTS_PAGE_SIZE = 5;

export interface RevenueRow {
  month: string;
  currency: string;
  grossCents: number;
  paymentCount: number;
}

export interface RevenueRead {
  rows: RevenueRow[];
  unavailable: 'view-missing' | 'blocked' | null;
}

/** Monthly gross from the view in 19-admin-console.sql. Aggregates are off in PostgREST, so this cannot be a client sum. */
export async function revenueByMonth(): Promise<RevenueRead> {
  const { data, error } = await supabase()
    .from('platform_revenue_monthly')
    .select('month, currency, gross_cents, payment_count')
    .order('month', { ascending: false })
    .limit(12);

  if (error) {
    const missing = error.code === 'PGRST205' || error.code === '42P01';
    return { rows: [], unavailable: missing ? 'view-missing' : 'blocked' };
  }

  return {
    rows: (data ?? []).map((row) => ({
      month: row.month,
      currency: row.currency,
      grossCents: Number(row.gross_cents),
      paymentCount: row.payment_count,
    })),
    unavailable: null,
  };
}

export interface PaymentRow {
  id: string;
  createdAt: string;
  amountCents: number | null;
  currency: string | null;
  status: PaymentStatus;
  coachName: string | null;
  clientName: string | null;
  planName: string | null;
  paymobOrderId: string | null;
}

export interface PaymentPage {
  rows: PaymentRow[];
  total: number;
}

export async function listPayments(page: number): Promise<PaymentPage> {
  const from = page * PAYMENTS_PAGE_SIZE;
  const { data, error, count } = await supabase()
    .from('payments')
    .select('id, created_at, amount_cents, currency, status, subscription_id, paymob_order_id', { count: 'exact' })
    .order('created_at', { ascending: false })
    .range(from, from + PAYMENTS_PAGE_SIZE - 1);
  if (error) throw new Error(error.message);
  if (!data || data.length === 0) return { rows: [], total: count ?? 0 };

  const subscriptionIds = [...new Set(data.map((row) => row.subscription_id).filter((id): id is string => Boolean(id)))];
  const subs =
    subscriptionIds.length > 0
      ? await supabase().from('subscriptions').select('id, coach_id, client_id, plan_id').in('id', subscriptionIds)
      : { data: [], error: null };
  if (subs.error) throw new Error(subs.error.message);

  const subById = new Map((subs.data ?? []).map((sub) => [sub.id, sub]));
  const planIds = [...new Set((subs.data ?? []).map((sub) => sub.plan_id))];
  const personIds = [
    ...new Set((subs.data ?? []).flatMap((sub) => [sub.coach_id, sub.client_id])),
  ];

  const [plans, people] = await Promise.all([
    planIds.length > 0 ? supabase().from('plans').select('id, name').in('id', planIds) : Promise.resolve({ data: [], error: null }),
    personIds.length > 0
      ? supabase().from('profiles').select('id, full_name').in('id', personIds)
      : Promise.resolve({ data: [], error: null }),
  ]);
  if (plans.error) throw new Error(plans.error.message);
  if (people.error) throw new Error(people.error.message);

  const planNames = new Map((plans.data ?? []).map((plan) => [plan.id, plan.name]));
  const names = new Map((people.data ?? []).map((person) => [person.id, person.full_name]));

  return {
    rows: data.map((row) => {
      const sub = row.subscription_id ? subById.get(row.subscription_id) : undefined;
      return {
        id: row.id,
        createdAt: row.created_at,
        amountCents: row.amount_cents,
        currency: row.currency,
        status: row.status,
        coachName: sub ? names.get(sub.coach_id) ?? null : null,
        clientName: sub ? names.get(sub.client_id) ?? null : null,
        planName: sub ? planNames.get(sub.plan_id) ?? null : null,
        paymobOrderId: row.paymob_order_id,
      };
    }),
    total: count ?? data.length,
  };
}

export interface SubscriptionRow {
  id: string;
  status: SubscriptionStatus;
  clientName: string | null;
  coachName: string | null;
  planName: string | null;
  priceCents: number | null;
  currency: string | null;
  startedAt: string | null;
  currentPeriodEnd: string | null;
  createdAt: string;
}

export interface SubscriptionPage {
  rows: SubscriptionRow[];
  total: number;
}

export async function listSubscriptions(params: { page: number; status: SubscriptionStatus | null }): Promise<SubscriptionPage> {
  const from = params.page * MONEY_PAGE_SIZE;
  let query = supabase()
    .from('subscriptions')
    .select('id, status, client_id, coach_id, plan_id, started_at, current_period_end, created_at', { count: 'exact' })
    .order('created_at', { ascending: false })
    .range(from, from + MONEY_PAGE_SIZE - 1);
  if (params.status) query = query.eq('status', params.status);

  const { data, error, count } = await query;
  if (error) throw new Error(error.message);
  if (!data || data.length === 0) return { rows: [], total: count ?? 0 };

  const planIds = [...new Set(data.map((row) => row.plan_id))];
  const personIds = [...new Set(data.flatMap((row) => [row.coach_id, row.client_id]))];

  const [plans, people] = await Promise.all([
    supabase().from('plans').select('id, name, price_cents, currency').in('id', planIds),
    supabase().from('profiles').select('id, full_name').in('id', personIds),
  ]);
  if (plans.error) throw new Error(plans.error.message);
  if (people.error) throw new Error(people.error.message);

  const planById = new Map((plans.data ?? []).map((plan) => [plan.id, plan]));
  const names = new Map((people.data ?? []).map((person) => [person.id, person.full_name]));

  return {
    rows: data.map((row) => {
      const plan = planById.get(row.plan_id);
      return {
        id: row.id,
        status: row.status,
        clientName: names.get(row.client_id) ?? null,
        coachName: names.get(row.coach_id) ?? null,
        planName: plan?.name ?? null,
        priceCents: plan ? plan.price_cents : null,
        currency: plan ? plan.currency : null,
        startedAt: row.started_at,
        currentPeriodEnd: row.current_period_end,
        createdAt: row.created_at,
      };
    }),
    total: count ?? data.length,
  };
}

export interface CoachEarningRow {
  coachId: string;
  name: string;
  currency: string;
  grossCents: number;
  paymentCount: number;
  lastPaymentAt: string | null;
}

export interface EarningsRead {
  rows: CoachEarningRow[];
  unavailable: 'view-missing' | 'blocked' | null;
}

export async function earningsByCoach(): Promise<EarningsRead> {
  const { data, error } = await supabase()
    .from('coach_earnings')
    .select('coach_id, currency, gross_cents, payment_count, last_payment_at')
    .order('gross_cents', { ascending: false })
    .limit(100);

  if (error) {
    const missing = error.code === 'PGRST205' || error.code === '42P01';
    return { rows: [], unavailable: missing ? 'view-missing' : 'blocked' };
  }
  if (!data || data.length === 0) return { rows: [], unavailable: null };

  const ids = data.map((row) => row.coach_id);
  const { data: people, error: peopleError } = await supabase().from('profiles').select('id, full_name').in('id', ids);
  if (peopleError) throw new Error(peopleError.message);
  const names = new Map((people ?? []).map((person) => [person.id, person.full_name]));

  return {
    rows: data.map((row) => ({
      coachId: row.coach_id,
      name: names.get(row.coach_id) ?? 'Unnamed coach',
      currency: row.currency,
      grossCents: Number(row.gross_cents),
      paymentCount: row.payment_count,
      lastPaymentAt: row.last_payment_at,
    })),
    unavailable: null,
  };
}
