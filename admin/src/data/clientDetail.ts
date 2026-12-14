import type { SubscriptionStatus } from '../lib/database.types';
import type { Activity } from './activity';
import { api } from '../lib/api';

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
    avatarUrl: string | null;
    phone: string | null;
    status: 'active' | 'suspended';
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

interface ApiClientDetail {
  user: {
    id: string;
    full_name: string | null;
    avatar_url: string | null;
    phone: string | null;
    status: 'active' | 'suspended';
    created_at: string;
  };
  subscription: {
    id: string;
    coach_id: string;
    coach_name: string | null;
    plan_name: string | null;
    price_cents: string | number | null;
    currency: string | null;
    interval_months: number | null;
    status: SubscriptionStatus;
    started_at: string | null;
    current_period_end: string | null;
  } | null;
  payments: { id: string; amount_cents: string | number; currency: string | null; status: string; created_at: string }[];
  goal: { goal: string | null; days_per_week: number | null; created_at: string } | null;
  last_activity: Activity | null;
}

/** One client, with his subscription, his money and his answers, from the API. */
export async function clientDetail(clientId: string): Promise<ClientDetail | null> {
  let data: ApiClientDetail;
  try {
    data = await api.get<ApiClientDetail>(`/api/v1/admin/clients/${clientId}`);
  } catch {
    return null;
  }

  return {
    client: {
      id: data.user.id,
      name: data.user.full_name,
      avatarUrl: data.user.avatar_url ?? null,
      phone: data.user.phone,
      status: data.user.status,
      joinedAt: data.user.created_at,
      activity: data.last_activity,
      lastSeenAt: null,
    },
    subscription: data.subscription
      ? {
          id: data.subscription.id,
          coachId: data.subscription.coach_id,
          coachName: data.subscription.coach_name,
          planName: data.subscription.plan_name,
          priceCents: data.subscription.price_cents === null ? null : Number(data.subscription.price_cents),
          currency: data.subscription.currency,
          intervalMonths: data.subscription.interval_months,
          status: data.subscription.status,
          startedAt: data.subscription.started_at,
          periodEnd: data.subscription.current_period_end,
        }
      : null,
    payments: data.payments.map((row) => ({
      id: row.id,
      amountCents: Number(row.amount_cents),
      currency: row.currency,
      status: row.status,
      createdAt: row.created_at,
    })),
    goal: data.goal
      ? {
          goal: data.goal.goal ?? '',
          experience: null,
          daysPerWeek: data.goal.days_per_week,
          completedAt: data.goal.created_at,
        }
      : null,
    lastSeenAvailable: false,
  };
}
