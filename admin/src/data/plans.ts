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

/** Who wrote the plan: a coach, or the club. */
export type PlanOrigin = 'coach' | 'admin';

export interface PlanRow {
  id: string;
  /** Null on a plan the club owns: it is shown on every coach's page. */
  coachId: string | null;
  coachName: string | null;
  coachEmail: string | null;
  origin: PlanOrigin;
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
  coach_id: string | null;
  coach_name: string | null;
  coach_email: string | null;
  origin: PlanOrigin | null;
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
    coachId: row.coach_id ?? null,
    coachName: row.coach_name,
    coachEmail: row.coach_email,
    // Rows written before the club sold plans of its own are all a coach's.
    origin: row.origin ?? 'coach',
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

export interface NewPlan {
  /** Null writes the plan for every coach. */
  coachId: string | null;
  name: string;
  nameAr: string;
  priceCents: number;
  intervalMonths: number;
  sessionsPerMonth: number | null;
  features: string[];
  featuresAr: string[];
}

/**
 * Write a plan the club owns.
 *
 * It is on sale as soon as it is written: the admin is the one who approves
 * plans, so there is nobody to approve his. The target decides where it shows:
 * every coach's page, or one coach's alone.
 */
export async function createPlan(input: NewPlan): Promise<PlanRow> {
  const data = await api.post<{ plan: ApiPlan }>('/api/v1/admin/plans', {
    coach_id: input.coachId,
    name: input.name,
    name_ar: input.nameAr,
    price_cents: input.priceCents,
    interval_months: input.intervalMonths,
    sessions_per_month: input.sessionsPerMonth ?? undefined,
    features: input.features,
    features_ar: input.featuresAr,
  });
  return toRow(data.plan);
}
