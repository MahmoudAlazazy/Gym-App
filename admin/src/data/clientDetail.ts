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
  goal: {
    goal: string;
    experience: string | null;
    daysPerWeek: number | null;
    completedAt: string | null;
    weightKg: number | null;
    heightCm: number | null;
    age: number | null;
  } | null;
  program: { id: string; title: string; weeks: number; active: boolean; createdAt: string } | null;
  progress: { sets: number; sessions: number; volumeKg: number; lastSessionAt: string | null } | null;
  formChecks: { total: number; watched: number; latestAt: string | null } | null;
  money: { paidCents: number; paidCount: number } | null;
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
  goal: {
    goal: string | null;
    days_per_week: number | null;
    weight_kg: string | number | null;
    height_cm: string | number | null;
    age: number | null;
    activity: string | null;
    created_at: string;
  } | null;
  last_activity: Activity | null;
  program: { id: string; title: string; weeks: number; is_active: boolean; created_at: string } | null;
  progress: { sets: number; sessions: number; volume_kg: string | number; last_session_at: string | null } | null;
  form_checks: { total: number; watched: number; latest_at: string | null } | null;
  money: { total: number; amount_cents: string | number } | null;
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
          experience: data.goal.activity,
          daysPerWeek: data.goal.days_per_week,
          completedAt: data.goal.created_at,
          weightKg: data.goal.weight_kg === null ? null : Number(data.goal.weight_kg),
          heightCm: data.goal.height_cm === null ? null : Number(data.goal.height_cm),
          age: data.goal.age,
        }
      : null,
    program: data.program
      ? {
          id: data.program.id,
          title: data.program.title,
          weeks: data.program.weeks,
          active: data.program.is_active,
          createdAt: data.program.created_at,
        }
      : null,
    progress: data.progress
      ? {
          sets: data.progress.sets,
          sessions: data.progress.sessions,
          volumeKg: Number(data.progress.volume_kg),
          lastSessionAt: data.progress.last_session_at,
        }
      : null,
    formChecks: data.form_checks
      ? { total: data.form_checks.total, watched: data.form_checks.watched, latestAt: data.form_checks.latest_at }
      : null,
    money: data.money ? { paidCents: Number(data.money.amount_cents), paidCount: data.money.total } : null,
    lastSeenAvailable: false,
  };
}
