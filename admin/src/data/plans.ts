import { api } from '../lib/api';

/**
 * The tiers coaches put up, and the ones waiting for review.
 *
 * A tier is written `pending` and stays off sale until an admin approves it, so
 * this is the only door between a coach's price and a client who can pay it.
 * The endpoints existed; nothing in the console called them.
 */

export const PLANS_PAGE_SIZE = 10;

export type PlanReviewStatus = 'pending' | 'approved' | 'rejected';

export interface PlanRow {
  id: string;
  coachId: string;
  coachName: string | null;
  coachEmail: string | null;
  name: string;
  nameAr: string | null;
  priceCents: number;
  currency: string;
  intervalMonths: number;
  sessionsPerMonth: number | null;
  features: string[];
  featuresAr: string[];
  reviewStatus: PlanReviewStatus;
  reviewNote: string | null;
  reviewedByName: string | null;
  isActive: boolean;
  updatedAt: string | null;
}

interface ApiPlan {
  id: string;
  coach_id: string;
  coach_name: string | null;
  coach_email: string | null;
  name: string;
  name_ar: string | null;
  price_cents: number | string;
  currency: string | null;
  interval_months: number;
  sessions_per_month: number | null;
  features: string[] | null;
  features_ar: string[] | null;
  review_status: PlanReviewStatus;
  review_note: string | null;
  reviewed_by_name: string | null;
  is_active: boolean;
  updated_at: string | null;
}

export interface PlanPage {
  rows: PlanRow[];
  total: number;
  /** Rows across every status, so an empty filter can be told from an empty table. */
  totalAll: number;
}

export async function listPlans(params: {
  status: PlanReviewStatus | null;
  page: number;
}): Promise<PlanPage> {
  const query = new URLSearchParams();
  if (params.status) query.set('status', params.status);
  query.set('page', String(params.page + 1));
  query.set('limit', String(PLANS_PAGE_SIZE));

  const [page_, all] = await Promise.all([
    api.get<{ items: ApiPlan[]; total: number }>(`/api/v1/admin/plans?${query.toString()}`),
    api.get<{ total: number }>('/api/v1/admin/plans?limit=1'),
  ]);

  return {
    rows: page_.items.map(toRow),
    total: page_.total ?? page_.items.length,
    totalAll: all.total ?? 0,
  };
}

function toRow(row: ApiPlan): PlanRow {
  return {
    id: row.id,
    coachId: row.coach_id,
    coachName: row.coach_name,
    coachEmail: row.coach_email,
    name: row.name,
    nameAr: row.name_ar,
    priceCents: Number(row.price_cents),
    currency: row.currency ?? 'EGP',
    intervalMonths: row.interval_months,
    sessionsPerMonth: row.sessions_per_month,
    features: row.features ?? [],
    featuresAr: row.features_ar ?? [],
    reviewStatus: row.review_status,
    reviewNote: row.review_note,
    reviewedByName: row.reviewed_by_name,
    isActive: row.is_active,
    updatedAt: row.updated_at,
  };
}

/** Approving puts the tier on sale; refusing keeps it off sale and carries the reason back. */
export async function reviewPlan(input: {
  planId: string;
  approve: boolean;
  note: string | null;
}): Promise<PlanReviewStatus> {
  const data = await api.patch<{ plan: { review_status: PlanReviewStatus } }>(
    `/api/v1/admin/plans/${input.planId}`,
    { review_status: input.approve ? 'approved' : 'rejected', review_note: input.note },
  );
  return data.plan.review_status;
}
