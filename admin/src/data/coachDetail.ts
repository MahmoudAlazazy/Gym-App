import { supabase } from '../lib/supabase';
import type { SubscriptionStatus } from '../lib/database.types';
import type { Activity } from './activity';
import { lastActivity, lastSeen } from './activity';

export interface CoachPlan {
  id: string;
  name: string;
  priceCents: number;
  currency: string;
  intervalMonths: number;
  isActive: boolean;
}

export interface CoachClient {
  id: string;
  name: string | null;
  subscriptionStatus: SubscriptionStatus;
  planName: string | null;
  startedAt: string | null;
  periodEnd: string | null;
  activity: Activity | null;
  lastSeenAt: string | null;
}

export interface CoachDetail {
  coach: {
    id: string;
    /** Null when the profile has no name; the screen supplies the words for that. */
    name: string | null;
    headline: string | null;
    bio: string | null;
    city: string | null;
    specialty: string | null;
    yearsExperience: number | null;
    rating: number;
    reviewsCount: number;
    clientsCount: number;
    isListed: boolean;
    appliedAt: string | null;
  };
  plans: CoachPlan[];
  clients: CoachClient[];
  activeSubscriptions: number;
  /** Null when the earnings view is not readable by this account. */
  earnings: { grossCents: number; currency: string; paymentCount: number } | null;
  /** False when the project has no last_seen_at column yet. */
  lastSeenAvailable: boolean;
}

/**
 * One coach, with the people under him.
 *
 * Everything here is read from tables, so the policies decide what comes back:
 * an admin gets any coach, a coach gets his own row and his own people, and a
 * coach id that is not his returns nothing rather than someone else's clients.
 */
export async function coachDetail(coachId: string): Promise<CoachDetail | null> {
  const { data: coach, error } = await supabase()
    .from('coaches')
    .select('id, display_name, headline, bio, city, specialty, years_experience, rating, reviews_count, clients_count, is_listed, applied_at')
    .eq('id', coachId)
    .maybeSingle();
  if (error) throw new Error(error.message);
  if (!coach) return null;

  const [profile, plans, subs, earnings] = await Promise.all([
    supabase().from('profiles').select('id, full_name').eq('id', coachId).maybeSingle(),
    supabase()
      .from('plans')
      .select('id, name, price_cents, currency, interval_months, is_active, sort_order')
      .eq('coach_id', coachId)
      .order('sort_order', { ascending: true }),
    supabase()
      .from('subscriptions')
      .select('id, client_id, plan_id, status, started_at, current_period_end, created_at')
      .eq('coach_id', coachId)
      .order('created_at', { ascending: false }),
    supabase().from('coach_earnings').select('coach_id, gross_cents, currency, payment_count').eq('coach_id', coachId).maybeSingle(),
  ]);
  if (plans.error) throw new Error(plans.error.message);
  if (subs.error) throw new Error(subs.error.message);

  const subscriptionRows = subs.data ?? [];
  const clientIds = [...new Set(subscriptionRows.map((row) => row.client_id))];
  const planIds = [...new Set(subscriptionRows.map((row) => row.plan_id))];

  const [clients, planRows, activity, seen] = await Promise.all([
    clientIds.length > 0
      ? supabase().from('profiles').select('id, full_name').in('id', clientIds)
      : Promise.resolve({ data: [], error: null }),
    planIds.length > 0
      ? supabase().from('plans').select('id, name').in('id', planIds)
      : Promise.resolve({ data: [], error: null }),
    lastActivity(clientIds),
    lastSeen(clientIds),
  ]);
  if (clients.error) throw new Error(clients.error.message);
  if (planRows.error) throw new Error(planRows.error.message);

  const clientNames = new Map((clients.data ?? []).map((row) => [row.id, row.full_name?.trim() || null]));
  const planNames = new Map((planRows.data ?? []).map((row) => [row.id, row.name]));

  // One line per person: his newest subscription, with an active one winning.
  const current = new Map<string, (typeof subscriptionRows)[number]>();
  for (const row of subscriptionRows) {
    const existing = current.get(row.client_id);
    if (!existing || (existing.status !== 'active' && row.status === 'active')) current.set(row.client_id, row);
  }

  const coachClients: CoachClient[] = [...current.values()].map((row) => ({
    id: row.client_id,
    name: clientNames.get(row.client_id) ?? null,
    subscriptionStatus: row.status,
    planName: planNames.get(row.plan_id) ?? null,
    startedAt: row.started_at,
    periodEnd: row.current_period_end,
    activity: activity.get(row.client_id) ?? null,
    lastSeenAt: seen?.get(row.client_id) ?? null,
  }));
  coachClients.sort((a, b) => (a.name ?? '').localeCompare(b.name ?? '', 'ar'));

  return {
    coach: {
      id: coach.id,
      name: coach.display_name?.trim() || profile.data?.full_name?.trim() || null,
      headline: coach.headline,
      bio: coach.bio,
      city: coach.city,
      specialty: coach.specialty,
      yearsExperience: coach.years_experience,
      rating: Number(coach.rating),
      reviewsCount: coach.reviews_count,
      clientsCount: coach.clients_count,
      isListed: coach.is_listed,
      appliedAt: coach.applied_at,
    },
    plans: (plans.data ?? []).map((plan) => ({
      id: plan.id,
      name: plan.name,
      priceCents: Number(plan.price_cents),
      currency: plan.currency,
      intervalMonths: plan.interval_months,
      isActive: plan.is_active,
    })),
    clients: coachClients,
    activeSubscriptions: subscriptionRows.filter((row) => row.status === 'active').length,
    earnings:
      earnings.error || !earnings.data
        ? null
        : {
            grossCents: Number(earnings.data.gross_cents),
            currency: earnings.data.currency,
            paymentCount: earnings.data.payment_count,
          },
    lastSeenAvailable: seen !== null,
  };
}
