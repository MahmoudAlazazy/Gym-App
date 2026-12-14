import { supabase } from '../lib/supabase';
import type { SubscriptionStatus } from '../lib/database.types';
import type { Activity } from './activity';
import { lastActivity, lastSeen } from './activity';

export interface ClientPayment {
  id: string;
  amountCents: number;
  currency: string | null;
  status: string;
  createdAt: string;
}

export interface ClientDetail {
  client: {
    id: string;
    name: string | null;
    phone: string | null;
    joinedAt: string;
    activity: Activity | null;
    lastSeenAt: string | null;
  };
  subscription: {
    id: string;
    coachId: string;
    coachName: string | null;
    planName: string | null;
    priceCents: number | null;
    currency: string | null;
    intervalMonths: number | null;
    status: SubscriptionStatus;
    startedAt: string | null;
    periodEnd: string | null;
  } | null;
  payments: ClientPayment[];
  goal: { goal: string; experience: string | null; daysPerWeek: number | null; completedAt: string | null } | null;
  lastSeenAvailable: boolean;
}

/**
 * One client, as the signed-in account may see him.
 *
 * An admin sees any client and the coach he is under. A coach sees only his own,
 * because `profiles_select` runs through can_view_profile and the subscription
 * query is scoped by subscriptions_select_party. A client id that is not his
 * comes back as null, not as a screen with holes in it.
 */
export async function clientDetail(clientId: string): Promise<ClientDetail | null> {
  const { data: profile, error } = await supabase()
    .from('profiles')
    .select('id, full_name, phone, created_at')
    .eq('id', clientId)
    .maybeSingle();
  if (error) throw new Error(error.message);
  if (!profile) return null;

  const [subs, goal, activity, seen] = await Promise.all([
    supabase()
      .from('subscriptions')
      .select('id, coach_id, plan_id, status, started_at, current_period_end, created_at')
      .eq('client_id', clientId)
      .order('created_at', { ascending: false }),
    supabase()
      .from('current_goal_profile')
      .select('client_id, goal, experience, days_per_week, completed_at')
      .eq('client_id', clientId)
      .maybeSingle(),
    lastActivity([clientId]),
    lastSeen([clientId]),
  ]);
  if (subs.error) throw new Error(subs.error.message);

  const subscriptionRows = subs.data ?? [];
  const current = subscriptionRows.find((row) => row.status === 'active') ?? subscriptionRows[0] ?? null;

  let subscription: ClientDetail['subscription'] = null;
  let payments: ClientPayment[] = [];

  if (current) {
    const [plan, coach] = await Promise.all([
      supabase().from('plans').select('id, name, price_cents, currency, interval_months').eq('id', current.plan_id).maybeSingle(),
      supabase().from('coaches').select('id, display_name').eq('id', current.coach_id).maybeSingle(),
    ]);
    if (plan.error) throw new Error(plan.error.message);
    if (coach.error) throw new Error(coach.error.message);

    subscription = {
      id: current.id,
      coachId: current.coach_id,
      coachName: coach.data?.display_name?.trim() || null,
      planName: plan.data?.name ?? null,
      priceCents: plan.data ? Number(plan.data.price_cents) : null,
      currency: plan.data?.currency ?? null,
      intervalMonths: plan.data?.interval_months ?? null,
      status: current.status,
      startedAt: current.started_at,
      periodEnd: current.current_period_end,
    };

    const { data: paid, error: paidError } = await supabase()
      .from('payments')
      .select('id, amount_cents, currency, status, created_at')
      .in('subscription_id', subscriptionRows.map((row) => row.id))
      .order('created_at', { ascending: false })
      .limit(20);
    if (paidError) throw new Error(paidError.message);
    payments = (paid ?? []).map((row) => ({
      id: row.id,
      amountCents: Number(row.amount_cents),
      currency: row.currency,
      status: row.status,
      createdAt: row.created_at,
    }));
  }

  return {
    client: {
      id: profile.id,
      name: profile.full_name?.trim() || null,
      phone: profile.phone,
      joinedAt: profile.created_at,
      activity: activity.get(clientId) ?? null,
      lastSeenAt: seen?.get(clientId) ?? null,
    },
    subscription,
    payments,
    goal:
      goal.error || !goal.data
        ? null
        : {
            goal: goal.data.goal,
            experience: goal.data.experience,
            daysPerWeek: goal.data.days_per_week,
            completedAt: goal.data.completed_at,
          },
    lastSeenAvailable: seen !== null,
  };
}
