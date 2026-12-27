import { api } from '../lib/api';

export interface CoachOverview {
  clients: number;
  activeSubscriptions: number;
  paidThisMonthCents: number;
  paidThisMonthCount: number;
  currency: string | null;
  plans: number;
}

interface ApiCoachHome {
  clients: { active: number; pending?: number };
  plans: number;
  paid_this_month: { gross_cents: number; payments: number; currency: string };
}

/**
 * A coach's own numbers, from the API.
 *
 * The API scopes the answer to the token it was given, so nothing here filters
 * by coach: a coach id from somewhere else cannot widen what comes back.
 */
export async function coachOverview(_coachId: string): Promise<CoachOverview> {
  const home = await api.get<ApiCoachHome>('/api/v1/coach/home');
  return {
    clients: Number(home.clients?.active ?? 0),
    activeSubscriptions: Number(home.clients?.active ?? 0),
    paidThisMonthCents: Number(home.paid_this_month?.gross_cents ?? 0),
    paidThisMonthCount: Number(home.paid_this_month?.payments ?? 0),
    currency: home.paid_this_month?.currency ?? null,
    plans: Number(home.plans ?? 0),
  };
}
