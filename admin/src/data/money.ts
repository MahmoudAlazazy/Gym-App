import type { PaymentStatus, SubscriptionStatus } from '../lib/database.types';
import { api } from '../lib/api';
import { t } from '../lib/copy';

export const MONEY_PAGE_SIZE = 20;
// The payments list pages five at a time: a longer page makes the screen taller
// than a printed page can hold, and the totals above it already carry the count.
export const PAYMENTS_PAGE_SIZE = 5;

/** The API books money in EGP unless a row says otherwise. */
const DEFAULT_CURRENCY = 'EGP';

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

interface ApiRevenue {
  commission: { coach_subscription_percent: number; client_payment_percent: number };
  items: { month: string; gross_cents: number; platform_cents: number; coach_cents: number; payments: number }[];
}

/** Monthly gross, straight from the API's own revenue read. */
export async function revenueByMonth(): Promise<RevenueRead> {
  try {
    const data = await api.get<ApiRevenue>('/api/v1/admin/revenue');
    return {
      rows: data.items.map((row) => ({
        month: row.month,
        currency: DEFAULT_CURRENCY,
        grossCents: Number(row.gross_cents),
        paymentCount: row.payments,
      })),
      unavailable: null,
    };
  } catch {
    return { rows: [], unavailable: 'blocked' };
  }
}

export interface PaymentRow {
  id: string;
  createdAt: string;
  amountCents: number | null;
  currency: string | null;
  status: PaymentStatus;
  coachName: string | null;
  clientName: string | null;
  paymobOrderId: string | null;
}

export interface PaymentPage {
  rows: PaymentRow[];
  total: number;
}

interface ApiPayment {
  id: string;
  created_at: string;
  amount_cents: string | number | null;
  currency: string | null;
  status: PaymentStatus;
  coach_name: string | null;
  client_name: string | null;
  method: string | null;
  reference: string | null;
}

export async function listPayments(page: number): Promise<PaymentPage> {
  const data = await api.get<{ items: ApiPayment[]; total: number }>(
    `/api/v1/admin/payments?page=${page + 1}&limit=${PAYMENTS_PAGE_SIZE}`,
  );
  return {
    rows: data.items.map((row) => ({
      id: row.id,
      createdAt: row.created_at,
      amountCents: row.amount_cents === null ? null : Number(row.amount_cents),
      currency: row.currency,
      status: row.status,
      coachName: row.coach_name,
      clientName: row.client_name,
      paymobOrderId: row.reference,
    })),
    total: data.total,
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

interface ApiSubscription {
  id: string;
  status: SubscriptionStatus;
  client_name: string | null;
  coach_name: string | null;
  plan_name: string | null;
  price_cents: string | number | null;
  currency: string | null;
  started_at: string | null;
  current_period_end: string | null;
  created_at: string;
}

export async function listSubscriptions(params: { page: number; status: SubscriptionStatus | null }): Promise<SubscriptionPage> {
  const query = new URLSearchParams({ page: String(params.page + 1), limit: String(MONEY_PAGE_SIZE) });
  if (params.status) query.set('status', params.status);
  const data = await api.get<{ items: ApiSubscription[]; total: number }>(`/api/v1/admin/subscriptions?${query.toString()}`);
  return {
    rows: data.items.map((row) => ({
      id: row.id,
      status: row.status,
      clientName: row.client_name,
      coachName: row.coach_name,
      planName: row.plan_name,
      priceCents: row.price_cents === null ? null : Number(row.price_cents),
      currency: row.currency,
      startedAt: row.started_at,
      currentPeriodEnd: row.current_period_end,
      createdAt: row.created_at,
    })),
    total: data.total,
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

interface ApiEarning {
  coach_id: string;
  coach_name: string | null;
  gross_cents: string | number;
  payments: number;
  last_payment_at: string | null;
}

export async function earningsByCoach(): Promise<EarningsRead> {
  try {
    const data = await api.get<{ items: ApiEarning[] }>('/api/v1/admin/coach-earnings');
    return {
      rows: data.items.map((row) => ({
        coachId: row.coach_id,
        name: row.coach_name?.trim() || t('مدرب بلا اسم'),
        currency: DEFAULT_CURRENCY,
        grossCents: Number(row.gross_cents),
        paymentCount: Number(row.payments),
        lastPaymentAt: row.last_payment_at ?? null,
      })),
      unavailable: null,
    };
  } catch {
    return { rows: [], unavailable: 'blocked' };
  }
}
