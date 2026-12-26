import type { PaymentStatus, SubscriptionStatus } from '../lib/database.types';
import type { PaymentKind } from '../domain/paymentKind';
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
  /** The three streams, and the platform's share of them, as the API read them. */
  clientCents: number;
  coachSubscriptionCents: number;
  clientPlanCents: number;
  platformCents: number;
  coachCents: number;
}

export interface RevenueRead {
  rows: RevenueRow[];
  unavailable: 'view-missing' | 'blocked' | null;
}

interface ApiRevenue {
  commission: { coach_subscription_percent: number; client_payment_percent: number };
  items: {
    month: string;
    gross_cents: number;
    platform_cents: number;
    coach_cents: number;
    payments: number;
    client_cents?: number;
    coach_subscription_cents?: number;
    client_plan_cents?: number;
  }[];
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
        clientCents: Number(row.client_cents ?? row.gross_cents),
        coachSubscriptionCents: Number(row.coach_subscription_cents ?? 0),
        clientPlanCents: Number(row.client_plan_cents ?? 0),
        platformCents: Number(row.platform_cents),
        coachCents: Number(row.coach_cents),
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
  kind: PaymentKind;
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
  kind?: PaymentKind;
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
      kind: row.kind ?? 'client_payment',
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
  /** The API's own split: the coach's rate is his, not the platform default. */
  commissionPercent: number | null;
  commissionCents: number;
  netCents: number;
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
  commission_percent?: number | string | null;
  commission_cents?: string | number;
  net_cents?: string | number;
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
        commissionPercent: row.commission_percent === null || row.commission_percent === undefined ? null : Number(row.commission_percent),
        commissionCents: Number(row.commission_cents ?? 0),
        netCents: Number(row.net_cents ?? row.gross_cents),
      })),
      unavailable: null,
    };
  } catch {
    return { rows: [], unavailable: 'blocked' };
  }
}

/** The client's own plan: what a client with no coach pays the platform. */
export interface ClientPlan {
  monthlyCents: number | null;
  quarterlyCents: number | null;
  updatedAt: string | null;
}

export async function readClientPlan(): Promise<ClientPlan> {
  const data = await api.get<{ settings: { key: string; value: unknown; updated_at: string }[] }>('/api/v1/admin/settings');
  const row = data.settings.find((entry) => entry.key === 'client_plan');
  const value = (row?.value ?? {}) as { monthly_cents?: number; quarterly_cents?: number | null };
  return {
    monthlyCents: value.monthly_cents === undefined ? null : Number(value.monthly_cents),
    quarterlyCents: value.quarterly_cents === null || value.quarterly_cents === undefined ? null : Number(value.quarterly_cents),
    updatedAt: row?.updated_at ?? null,
  };
}

export async function saveClientPlan(input: { monthlyCents: number; quarterlyCents: number | null }): Promise<void> {
  await api.put('/api/v1/admin/settings/client-plan', {
    monthly_cents: input.monthlyCents,
    quarterly_cents: input.quarterlyCents,
  });
}

export interface RecordPaymentInput {
  kind: PaymentKind;
  /** How long the money buys, in months: 1 to 12. */
  durationMonths: number;
  amountCents: number;
  coachId: string | null;
  clientId: string | null;
  method: string | null;
  reference: string | null;
}

/** Write a payment by hand. The API decides the split; the console only sends the kind. */
export async function recordPayment(input: RecordPaymentInput): Promise<void> {
  await api.post('/api/v1/admin/payments', {
    kind: input.kind,
    duration_months: input.durationMonths,
    amount_cents: input.amountCents,
    coach_id: input.coachId ?? undefined,
    client_id: input.clientId ?? undefined,
    method: input.method ?? undefined,
    reference: input.reference ?? undefined,
    status: 'paid',
  });
}

export interface ClientOption {
  id: string;
  name: string;
}

/** Every client, for the manual payment form's picker. */
export async function listClientOptions(): Promise<ClientOption[]> {
  const page = await api.get<{ items: { id: string; full_name: string | null }[] }>('/api/v1/admin/users?role=client&limit=100&page=1');
  return page.items
    .map((row) => ({ id: row.id, name: row.full_name?.trim() || t('بلا اسم') }))
    .sort((a, b) => a.name.localeCompare(b.name, 'ar'));
}

/** One place money can be sent: the admin's list, never a constant here. */
export interface PaymentDestinationRow {
  kind: string;
  label: string;
  value: string;
}

const DEFAULT_DESTINATIONS: PaymentDestinationRow[] = [
  { kind: 'vodafone_cash', label: t('فودافون كاش'), value: '' },
  { kind: 'instapay', label: t('إنستاباي'), value: '' },
  { kind: 'bank', label: t('حساب بنكي'), value: '' },
];

/**
 * Where a client or a coach sends the money, read from settings.
 *
 * The three known destinations are shown even before the admin has filled them,
 * so the screen says what is missing instead of hiding the row. Anything else he
 * added comes back as it was saved.
 */
export async function readPaymentDestinations(): Promise<PaymentDestinationRow[]> {
  const data = await api.get<{ settings: { key: string; value: unknown }[] }>('/api/v1/admin/settings');
  const row = data.settings.find((entry) => entry.key === 'payment_destinations');
  const raw = (row?.value ?? {}) as { items?: PaymentDestinationRow[] } | PaymentDestinationRow[];
  const items = Array.isArray(raw) ? raw : (raw.items ?? []);
  const known = new Map(items.map((item) => [item.kind, item]));
  const merged = DEFAULT_DESTINATIONS.map((preset) => known.get(preset.kind) ?? preset);
  const extras = items.filter((item) => !DEFAULT_DESTINATIONS.some((preset) => preset.kind === item.kind));
  return [...merged, ...extras];
}

export async function savePaymentDestinations(items: PaymentDestinationRow[]): Promise<void> {
  await api.put('/api/v1/admin/settings/payment-destinations', {
    items: items.filter((item) => item.value.trim() !== ''),
  });
}
