import { supabase } from '../lib/supabase';
import type { SubscriptionStatus } from '../lib/database.types';
import type { SubscriptionRow } from '../domain/subscription';

export const SUBSCRIPTIONS_PAGE_SIZE = 20;

export interface SubscriptionPage {
  rows: SubscriptionRow[];
  total: number;
}

/**
 * Every subscription the signed-in account may see.
 *
 * No role filter is sent on purpose: `subscriptions_select_party` returns the
 * client's and the coach's own rows, so an admin sees all of them and a coach
 * sees exactly his. The screen and the database agree without the screen having
 * to be trusted.
 */
export async function listSubscriptions(params: {
  status: SubscriptionStatus | null;
  search: string;
  page: number;
}): Promise<SubscriptionPage> {
  const from = params.page * SUBSCRIPTIONS_PAGE_SIZE;
  let query = supabase()
    .from('subscriptions')
    .select('id, client_id, coach_id, plan_id, status, started_at, current_period_end, created_at', { count: 'exact' })
    .order('created_at', { ascending: false })
    .range(from, from + SUBSCRIPTIONS_PAGE_SIZE - 1);

  if (params.status) query = query.eq('status', params.status);

  const { data, error, count } = await query;
  if (error) throw new Error(error.message);
  if (!data || data.length === 0) return { rows: [], total: count ?? 0 };

  const clientIds = [...new Set(data.map((row) => row.client_id))];
  const coachIds = [...new Set(data.map((row) => row.coach_id))];
  const planIds = [...new Set(data.map((row) => row.plan_id))];

  const [clients, coaches, plans] = await Promise.all([
    supabase().from('profiles').select('id, full_name').in('id', clientIds),
    supabase().from('coaches').select('id, display_name').in('id', coachIds),
    supabase().from('plans').select('id, name, price_cents, currency, interval_months').in('id', planIds),
  ]);
  if (clients.error) throw new Error(clients.error.message);
  if (coaches.error) throw new Error(coaches.error.message);
  if (plans.error) throw new Error(plans.error.message);

  const clientNames = new Map((clients.data ?? []).map((row) => [row.id, row.full_name?.trim() || null]));
  const coachNames = new Map((coaches.data ?? []).map((row) => [row.id, row.display_name?.trim() || null]));
  const planById = new Map((plans.data ?? []).map((row) => [row.id, row]));

  const term = params.search.trim().toLowerCase();
  const rows = data
    .map((row): SubscriptionRow => {
      const plan = planById.get(row.plan_id);
      return {
        id: row.id,
        clientId: row.client_id,
        clientName: clientNames.get(row.client_id) ?? null,
        coachId: row.coach_id,
        coachName: coachNames.get(row.coach_id) ?? null,
        planName: plan?.name ?? null,
        priceCents: plan ? Number(plan.price_cents) : null,
        currency: plan?.currency ?? null,
        intervalMonths: plan?.interval_months ?? null,
        status: row.status,
        startedAt: row.started_at,
        periodEnd: row.current_period_end,
        createdAt: row.created_at,
      };
    })
    .filter((row) =>
      term === ''
        ? true
        : `${row.clientName ?? ''} ${row.coachName ?? ''} ${row.planName ?? ''}`.toLowerCase().includes(term),
    );

  return { rows, total: count ?? rows.length };
}
