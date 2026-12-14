import type { AdminClientRow } from '../domain/client';
import type { SubscriptionStatus } from '../lib/database.types';
import { supabase } from '../lib/supabase';

export const CLIENTS_PAGE_SIZE = 20;

export interface ClientPage {
  rows: AdminClientRow[];
  total: number;
  /** True when clients exist on coaches but no subscription row was readable. */
  subscriptionsLookBlocked: boolean;
}

export async function listClients(params: { search: string; page: number }): Promise<ClientPage> {
  const from = params.page * CLIENTS_PAGE_SIZE;
  let query = supabase()
    .from('profiles')
    .select('id, full_name, created_at', { count: 'exact' })
    .eq('role', 'client')
    .order('created_at', { ascending: false })
    .range(from, from + CLIENTS_PAGE_SIZE - 1);

  const term = params.search.trim();
  if (term.length > 0) query = query.ilike('full_name', `%${term}%`);

  const { data, error, count } = await query;
  if (error) throw new Error(error.message);
  if (!data || data.length === 0) return { rows: [], total: count ?? 0, subscriptionsLookBlocked: false };

  const ids = data.map((row) => row.id);

  const [subs, goals] = await Promise.all([
    supabase()
      .from('subscriptions')
      .select('client_id, status, plan_id, coach_id, started_at, created_at')
      .in('client_id', ids)
      .order('created_at', { ascending: false }),
    supabase().from('current_goal_profile').select('client_id, goal, completed_at').in('client_id', ids),
  ]);
  if (subs.error) throw new Error(subs.error.message);
  if (goals.error) throw new Error(goals.error.message);

  const currentSub = new Map<string, { status: SubscriptionStatus; planId: string; coachId: string }>();
  for (const sub of subs.data ?? []) {
    const existing = currentSub.get(sub.client_id);
    if (!existing || (existing.status !== 'active' && sub.status === 'active')) {
      currentSub.set(sub.client_id, { status: sub.status, planId: sub.plan_id, coachId: sub.coach_id });
    }
  }

  const planIds = [...new Set([...currentSub.values()].map((sub) => sub.planId))];
  const coachIds = [...new Set([...currentSub.values()].map((sub) => sub.coachId))];

  const [plans, coachNames, coachProfiles] = await Promise.all([
    planIds.length > 0 ? supabase().from('plans').select('id, name').in('id', planIds) : Promise.resolve({ data: [], error: null }),
    coachIds.length > 0
      ? supabase().from('coaches').select('id, display_name').in('id', coachIds)
      : Promise.resolve({ data: [], error: null }),
    coachIds.length > 0
      ? supabase().from('profiles').select('id, full_name').in('id', coachIds)
      : Promise.resolve({ data: [], error: null }),
  ]);
  if (plans.error) throw new Error(plans.error.message);
  if (coachNames.error) throw new Error(coachNames.error.message);
  if (coachProfiles.error) throw new Error(coachProfiles.error.message);

  const planNames = new Map((plans.data ?? []).map((plan) => [plan.id, plan.name]));
  const names = new Map<string, string>();
  for (const profile of coachProfiles.data ?? []) if (profile.full_name) names.set(profile.id, profile.full_name);
  for (const coach of coachNames.data ?? []) if (coach.display_name) names.set(coach.id, coach.display_name);

  const goalRows = new Map((goals.data ?? []).map((row) => [row.client_id, row]));

  const rows = data.map((profile): AdminClientRow => {
    const sub = currentSub.get(profile.id);
    const goal = goalRows.get(profile.id);
    return {
      id: profile.id,
      name: profile.full_name?.trim() || 'Unnamed',
      coachName: sub ? names.get(sub.coachId) ?? null : null,
      subscriptionStatus: sub?.status ?? null,
      planName: sub ? planNames.get(sub.planId) ?? null : null,
      goal: goal?.goal ?? null,
      goalComplete: Boolean(goal?.completed_at),
      joinedAt: profile.created_at,
    };
  });

  return {
    rows,
    total: count ?? rows.length,
    subscriptionsLookBlocked: rows.length > 0 && rows.every((row) => row.subscriptionStatus === null),
  };
}
