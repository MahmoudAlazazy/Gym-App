import { api } from '../lib/api';

/** A list: rows, or the reason it could not be read. Never a silent empty. */
export type Read<T> = { state: 'ok'; rows: T[] } | { state: 'unreadable'; reason: string };

/** One month of paid money, as the overview read returns it. */
export interface MonthPoint {
  /** "2026-12" */
  month: string;
  grossCents: number;
  currency: string;
  paymentCount: number;
}

export interface OverviewData {
  clients: number;
  coaches: number;
  activeSubscriptions: number;
  pendingSubscriptions: number;
  /** True when clients exist but no subscription row came back. */
  subscriptionsLookBlocked: boolean;
  /** The months the API returned, oldest first. */
  months: MonthPoint[];
  /** Accounts an admin suspended: a count, with the list on its own page. */
  suspendedUsers: number;
  /** Receipts waiting for a review: the queue itself lives on its own page. */
  receiptsWaiting: number;
  /** Accounts created in the current week, the API's own weekly bucket. */
  signupsThisWeek: number;
}


/** The API books money in EGP unless a row says otherwise. */
const CURRENCY = 'EGP';

interface ApiOverview {
  users: { total: number; clients: number; coaches: number; suspended: number };
  subscriptions: { pending: number; active: number };
  receipts: { waiting: number };
  coaches_clients: number;
  signups: { week: string; total: number }[];
  revenue: { month: string; gross_cents: number | string; payments: number }[];
}

/**
 * The dashboard: the API's own overview read, and nothing else.
 *
 * It used to pull the newest members and the coaches' ranking onto this screen,
 * which made a dashboard that also listed records. Those are pages of their own
 * now; this read returns figures, and the screen links to the lists.
 */
export async function loadOverview(): Promise<OverviewData> {
  const data = await api.get<ApiOverview>('/api/v1/admin/overview');

  return {
    clients: data.users.clients,
    coaches: data.users.coaches,
    activeSubscriptions: data.subscriptions.active,
    pendingSubscriptions: data.subscriptions.pending,
    subscriptionsLookBlocked: data.subscriptions.active === 0 && data.users.clients > 0,
    months: [...data.revenue]
      .map((row) => ({
        month: row.month,
        grossCents: Number(row.gross_cents),
        currency: CURRENCY,
        paymentCount: row.payments,
      }))
      .sort((a, b) => a.month.localeCompare(b.month)),
    suspendedUsers: data.users.suspended ?? 0,
    receiptsWaiting: data.receipts?.waiting ?? 0,
    // The API buckets signups by week over eight weeks; the last bucket is the
    // current week. Summing them would report two months as "this week".
    signupsThisWeek: Number(data.signups[data.signups.length - 1]?.total ?? 0),
  };
}
