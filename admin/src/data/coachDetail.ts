import type { SubscriptionStatus } from '../lib/database.types';
import type { Activity } from './activity';
import { api } from '../lib/api';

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
    /** Null when the account has no name; the screen supplies the words for that. */
    name: string | null;
    avatarUrl: string | null;
    email: string | null;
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
    accountStatus: 'active' | 'suspended';
  };
  plans: CoachPlan[];
  clients: CoachClient[];
  activeSubscriptions: number;
  /** Null when the money read did not come back. */
  earnings: { grossCents: number; currency: string; paymentCount: number } | null;
  /** The API has no "opened the app" column yet, so the console never claims one. */
  lastSeenAvailable: boolean;
}

interface ApiCoachDetail {
  coach: {
    id: string;
    name: string | null;
    avatar_url: string | null;
    email: string | null;
    headline: string | null;
    bio: string | null;
    city: string | null;
    specialities: string[] | string | null;
    years_experience: number | null;
    rating: number;
    reviews_count: number;
    clients_count: number;
    is_listed: boolean;
    applied_at: string | null;
    account_status: 'active' | 'suspended';
  };
  plans: { id: string; name: string; price_cents: number; currency: string; interval_months: number; is_active: boolean }[];
  clients: {
    id: string;
    name: string | null;
    subscription_status: SubscriptionStatus;
    plan_name: string | null;
    started_at: string | null;
    period_end: string | null;
    last_activity: Activity | null;
  }[];
  active_subscriptions: number;
  earnings: { gross_cents: number; currency: string; payment_count: number } | null;
}

/** One coach, with the people under him, from the API. */
export async function coachDetail(coachId: string): Promise<CoachDetail | null> {
  let data: ApiCoachDetail;
  try {
    data = await api.get<ApiCoachDetail>(`/api/v1/admin/coaches/${coachId}`);
  } catch {
    return null;
  }

  const specialty = Array.isArray(data.coach.specialities)
    ? data.coach.specialities.join(' · ')
    : data.coach.specialities;

  return {
    coach: {
      id: data.coach.id,
      name: data.coach.name,
      avatarUrl: data.coach.avatar_url ?? null,
      email: data.coach.email,
      headline: data.coach.headline,
      bio: data.coach.bio,
      city: data.coach.city,
      specialty: specialty ?? null,
      yearsExperience: data.coach.years_experience,
      rating: Number(data.coach.rating ?? 0),
      reviewsCount: data.coach.reviews_count ?? 0,
      clientsCount: data.coach.clients_count ?? 0,
      isListed: data.coach.is_listed,
      appliedAt: data.coach.applied_at,
      accountStatus: data.coach.account_status,
    },
    plans: data.plans.map((plan) => ({
      id: plan.id,
      name: plan.name,
      priceCents: Number(plan.price_cents),
      currency: plan.currency,
      intervalMonths: plan.interval_months,
      isActive: plan.is_active,
    })),
    clients: data.clients.map((row) => ({
      id: row.id,
      name: row.name,
      subscriptionStatus: row.subscription_status,
      planName: row.plan_name,
      startedAt: row.started_at,
      periodEnd: row.period_end,
      activity: row.last_activity,
      lastSeenAt: null,
    })),
    activeSubscriptions: data.active_subscriptions,
    earnings: data.earnings
      ? {
          grossCents: Number(data.earnings.gross_cents),
          currency: data.earnings.currency,
          paymentCount: Number(data.earnings.payment_count),
        }
      : null,
    lastSeenAvailable: false,
  };
}
