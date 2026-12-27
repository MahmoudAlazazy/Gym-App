import type { SubscriptionStatus } from '../lib/database.types';
import type { SubscriptionRow } from '../domain/subscription';
import { api } from '../lib/api';

export const SUBSCRIPTIONS_PAGE_SIZE = 20;

export interface SubscriptionPage {
  rows: SubscriptionRow[];
  total: number;
}

interface ApiSubscription {
  id: string;
  client_id: string;
  coach_id: string;
  status: SubscriptionStatus;
  client_name: string | null;
  coach_name: string | null;
  plan_name: string | null;
  price_cents: string | number | null;
  currency: string | null;
  interval_months: number | null;
  started_at: string | null;
  current_period_end: string | null;
  created_at: string;
}

/**
 * Every subscription, from the API.
 *
 * The API is the authority on who may see which rows: an admin sees all of them,
 * a coach sees his own, and the console adds no filter of its own.
 */
export async function listSubscriptions(params: {
  status: SubscriptionStatus | null;
  search: string;
  page: number;
}): Promise<SubscriptionPage> {
  const query = new URLSearchParams({ page: String(params.page + 1), limit: String(SUBSCRIPTIONS_PAGE_SIZE) });
  if (params.status) query.set('status', params.status);
  const data = await api.get<{ items: ApiSubscription[]; total: number }>(`/api/v1/admin/subscriptions?${query.toString()}`);

  const term = params.search.trim().toLowerCase();
  const rows = data.items
    .map((row): SubscriptionRow => ({
      id: row.id,
      clientId: row.client_id,
      clientName: row.client_name,
      coachId: row.coach_id,
      coachName: row.coach_name,
      planName: row.plan_name,
      priceCents: row.price_cents === null ? null : Number(row.price_cents),
      currency: row.currency,
      intervalMonths: row.interval_months,
      status: row.status,
      startedAt: row.started_at,
      periodEnd: row.current_period_end,
      createdAt: row.created_at,
    }))
    .filter((row) =>
      term === ''
        ? true
        : `${row.clientName ?? ''} ${row.coachName ?? ''} ${row.planName ?? ''}`.toLowerCase().includes(term),
    );

  return { rows, total: data.total };
}
