import type { CommissionConfig } from '../domain/commission';
import { earningsByCoach, listPayments, revenueByMonth, type CoachEarningRow, type PaymentRow } from './money';
import { readSettings } from './settings';
import { api } from '../lib/api';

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
  /** Kept for the screen's wording: the API does not keep a per-coach counter. */
  clientsCountedByCoaches: number;
  /** True when coaches count clients but no subscription row came back. */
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

const LATEST_PAYMENTS = 5;
const TOP_COACHES = 3;

interface ApiOverview {
  users: { total: number; clients: number; coaches: number; suspended: number };
  subscriptions: { pending: number; active: number };
  receipts: { waiting: number };
  coaches_clients: number;
  signups: { week: string; total: number }[];
  revenue: { month: string; gross_cents: number; payments: number }[];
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
    if (read.unavailable) {
      return { state: 'unreadable', reason: 'Coach earnings did not come back, so no coach can be ranked.' };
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

/** The dashboard, from the API's own overview read plus the money screens' reads. */
export async function loadOverview(): Promise<OverviewData> {
  const data = await api.get<ApiOverview>('/api/v1/admin/overview');
  const [revenue, settings, latestPayments, topCoaches] = await Promise.all([
    revenueByMonth(),
    readSettings(),
    readLatestPayments(),
    readTopCoaches(),
  ]);

  const now = new Date();
  const key = `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, '0')}`;
  const thisMonth = data.revenue.filter((row) => row.month.startsWith(key));
  const revenueThisMonth: MonthRevenue | null =
    revenue.unavailable !== null
      ? null
      : thisMonth.length === 0
        ? { grossCents: 0, currency: 'EGP', paymentCount: 0 }
        : thisMonth.reduce(
            (acc, row) => ({
              grossCents: acc.grossCents + Number(row.gross_cents),
              currency: acc.currency,
              paymentCount: acc.paymentCount + row.payments,
            }),
            { grossCents: 0, currency: 'EGP', paymentCount: 0 },
          );

  return {
    coaches: data.users.coaches,
    clients: data.users.clients,
    activeSubscriptions: data.subscriptions.active,
    clientsCountedByCoaches: Number(data.coaches_clients ?? 0),
    subscriptionsLookBlocked: data.subscriptions.active === 0 && data.users.clients > 0,
    revenueThisMonth,
    revenueUnavailable: revenue.unavailable,
    signups: data.signups.map((row) => ({ weekStart: row.week, count: row.total })),
    signupsTruncated: false,
    commission: {
      percentCoachSubscription: settings.status === 'ok' ? settings.settings.commissionPercentCoachSubscription : null,
      percentClientPayment: settings.status === 'ok' ? settings.settings.commissionPercentClientPayment : null,
      basis: settings.status === 'ok' ? settings.settings.commissionBasis : null,
    },
    settingsIssue: settings.status === 'ok' ? null : settings.status,
    pendingApplications: { state: 'ok', count: data.subscriptions.pending },
    pendingReceipts: { state: 'ok', count: data.receipts.waiting },
    latestPayments,
    topCoaches,
  };
}
