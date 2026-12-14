import type { CommissionConfig } from '../domain/commission';
import { earningsByCoach, listPayments, type CoachEarningRow, type PaymentRow } from './money';
import { readSettings } from './settings';
import { supabase } from '../lib/supabase';

export interface MonthRevenue {
  grossCents: number;
  currency: string;
  paymentCount: number;
}

export interface SignupWeek {
  weekStart: string;
  count: number;
}

/** A queue count: a number, or the reason it could not be read. Never a silent zero. */
export type CountRead = { state: 'ok'; count: number } | { state: 'unreadable'; reason: string };

/** A list: rows, or the reason it could not be read. */
export type ListRead<T> = { state: 'ok'; rows: T[] } | { state: 'unreadable'; reason: string };

export interface OverviewData {
  coaches: number;
  clients: number;
  activeSubscriptions: number;
  /** Sum of coaches.clients_count, which a trigger keeps in step with subscriptions. */
  clientsCountedByCoaches: number;
  /** True when coaches count clients but the admin sees no subscription rows. */
  subscriptionsLookBlocked: boolean;
  revenueThisMonth: MonthRevenue | null;
  revenueUnavailable: 'view-missing' | 'blocked' | null;
  signups: SignupWeek[];
  signupsTruncated: boolean;
  commission: CommissionConfig;
  settingsIssue: 'missing-table' | 'no-row' | 'denied' | null;
  /** The two review queues, for the attention card. */
  pendingApplications: CountRead;
  pendingReceipts: CountRead;
  latestPayments: ListRead<PaymentRow>;
  topCoaches: ListRead<CoachEarningRow>;
}

const SIGNUP_WINDOW_WEEKS = 12;
const SIGNUP_ROW_CAP = 1000;
const LATEST_PAYMENTS = 5;
const TOP_COACHES = 3;

async function countRows(
  table: 'coaches' | 'profiles' | 'subscriptions',
  filter?: { column: string; value: string },
): Promise<number> {
  let query = supabase().from(table).select('*', { count: 'exact', head: true });
  if (filter) query = query.eq(filter.column, filter.value);
  const { count, error } = await query;
  if (error) throw new Error(error.message);
  return count ?? 0;
}

function toCount(result: { count: number | null; error: { message: string } | null }, what: string): CountRead {
  return result.error
    ? { state: 'unreadable', reason: `${what} could not be read: ${result.error.message}` }
    : { state: 'ok', count: result.count ?? 0 };
}

async function readLatestPayments(): Promise<ListRead<PaymentRow>> {
  try {
    const page = await listPayments(0);
    return { state: 'ok', rows: page.rows.slice(0, LATEST_PAYMENTS) };
  } catch (error) {
    return { state: 'unreadable', reason: `The latest payments could not be read: ${(error as Error).message}` };
  }
}

async function readTopCoaches(): Promise<ListRead<CoachEarningRow>> {
  try {
    const read = await earningsByCoach();
    if (read.unavailable === 'view-missing') {
      return { state: 'unreadable', reason: 'The earnings view is not on the project yet, so no coach can be ranked.' };
    }
    if (read.unavailable === 'blocked') {
      return { state: 'unreadable', reason: 'The admin read policy on payments is missing, so earnings cannot be ranked.' };
    }
    const ranked = read.rows
      .filter((row) => row.grossCents > 0)
      .sort((a, b) => b.grossCents - a.grossCents)
      .slice(0, TOP_COACHES);
    return { state: 'ok', rows: ranked };
  } catch (error) {
    return { state: 'unreadable', reason: `Coach earnings could not be read: ${(error as Error).message}` };
  }
}

export async function loadOverview(): Promise<OverviewData> {
  const since = new Date(Date.now() - SIGNUP_WINDOW_WEEKS * 7 * 86_400_000).toISOString();

  const [
    coaches,
    clients,
    activeSubscriptions,
    coachRows,
    signupRows,
    revenue,
    settings,
    applicationCount,
    receiptCount,
  ] = await Promise.all([
    countRows('coaches'),
    countRows('profiles', { column: 'role', value: 'client' }),
    countRows('subscriptions', { column: 'status', value: 'active' }),
    supabase().from('coaches').select('clients_count').range(0, 999),
    supabase()
      .from('profiles')
      .select('created_at')
      .gte('created_at', since)
      .order('created_at', { ascending: false })
      .limit(SIGNUP_ROW_CAP),
    supabase().from('platform_revenue_monthly').select('month, currency, gross_cents, payment_count'),
    readSettings(),
    supabase().from('coach_applications').select('*', { count: 'exact', head: true }).eq('status', 'pending'),
    supabase().from('subscriptions').select('*', { count: 'exact', head: true }).eq('status', 'pending'),
  ]);

  if (coachRows.error) throw new Error(coachRows.error.message);
  if (signupRows.error) throw new Error(signupRows.error.message);

  const [latestPayments, topCoaches] = await Promise.all([readLatestPayments(), readTopCoaches()]);

  const clientsCountedByCoaches = (coachRows.data ?? []).reduce((sum, row) => sum + (row.clients_count ?? 0), 0);

  let revenueThisMonth: MonthRevenue | null = null;
  let revenueUnavailable: OverviewData['revenueUnavailable'] = null;
  if (revenue.error) {
    const code = revenue.error.code;
    revenueUnavailable = code === 'PGRST205' || code === '42P01' ? 'view-missing' : 'blocked';
  } else {
    const now = new Date();
    const key = `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, '0')}`;
    const rows = (revenue.data ?? []).filter((row) => row.month.startsWith(key));
    revenueThisMonth =
      rows.length === 0
        ? { grossCents: 0, currency: 'EGP', paymentCount: 0 }
        : rows.reduce(
            (acc, row) => ({
              grossCents: acc.grossCents + Number(row.gross_cents),
              currency: row.currency,
              paymentCount: acc.paymentCount + row.payment_count,
            }),
            { grossCents: 0, currency: rows[0].currency, paymentCount: 0 },
          );
  }

  const buckets = new Map<string, number>();
  for (let index = SIGNUP_WINDOW_WEEKS - 1; index >= 0; index -= 1) {
    const date = new Date(Date.now() - index * 7 * 86_400_000);
    const day = (date.getUTCDay() + 6) % 7;
    const monday = new Date(date.getTime() - day * 86_400_000);
    buckets.set(monday.toISOString().slice(0, 10), 0);
  }
  for (const row of signupRows.data ?? []) {
    const date = new Date(row.created_at);
    const day = (date.getUTCDay() + 6) % 7;
    const monday = new Date(date.getTime() - day * 86_400_000).toISOString().slice(0, 10);
    if (buckets.has(monday)) buckets.set(monday, (buckets.get(monday) ?? 0) + 1);
  }

  return {
    coaches,
    clients,
    activeSubscriptions,
    clientsCountedByCoaches,
    subscriptionsLookBlocked: activeSubscriptions === 0 && clientsCountedByCoaches > 0,
    revenueThisMonth,
    revenueUnavailable,
    signups: [...buckets.entries()].map(([weekStart, count]) => ({ weekStart, count })),
    signupsTruncated: (signupRows.data ?? []).length >= SIGNUP_ROW_CAP,
    commission: {
      percentCoachSubscription:
        settings.status === 'ok' ? settings.settings.commissionPercentCoachSubscription : null,
      percentClientPayment: settings.status === 'ok' ? settings.settings.commissionPercentClientPayment : null,
      basis: settings.status === 'ok' ? settings.settings.commissionBasis : null,
    },
    settingsIssue: settings.status === 'ok' ? null : settings.status,
    pendingApplications: toCount(applicationCount, 'The application queue'),
    pendingReceipts: toCount(receiptCount, 'The receipt queue'),
    latestPayments,
    topCoaches,
  };
}
