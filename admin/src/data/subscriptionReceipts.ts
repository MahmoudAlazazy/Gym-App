import type { PendingReceipt, ReceiptFilter, ReviewDecision } from '../domain/subscriptionReceipt';
import type { SubscriptionStatus } from '../lib/database.types';
import { api } from '../lib/api';
import type { ApiPathFilled } from '../lib/api.generated';

export const RECEIPTS_PAGE_SIZE = 20;

export interface ReceiptQueue {
  rows: PendingReceipt[];
  total: number;
  /** Rows across every status, so an empty filter can be told from an unreadable table. */
  totalAll: number;
}

interface ApiReceipt {
  id: string;
  client_id: string;
  status: SubscriptionStatus;
  receipt_url: string | null;
  reviewed_at: string | null;
  review_note: string | null;
  created_at: string;
  client_name: string | null;
  coach_name: string | null;
  plan_name: string | null;
  price_cents: string | number | null;
  currency: string | null;
  interval_months: number | null;
  reviewed_by_name: string | null;
}

/**
 * The receipt queue, from the API.
 *
 * A receipt on the API is an upload URL, not a path in a private bucket, so the
 * picture the admin judges is the URL the row carries.
 */
export async function listReceipts(params: { status: ReceiptFilter; page: number }): Promise<ReceiptQueue> {
  const query = new URLSearchParams({ page: String(params.page + 1), limit: String(RECEIPTS_PAGE_SIZE) });
  if (params.status) query.set('status', params.status);
  const [page_, pending] = await Promise.all([
    api.get<{ items: ApiReceipt[]; total: number }>(`/api/v1/admin/receipts?${query.toString()}`),
    api.get<{ items: ApiReceipt[]; total: number }>('/api/v1/admin/receipts?status=pending&limit=100'),
  ]);

  return {
    total: page_.total,
    totalAll: pending.total,
    rows: page_.items.map((row) => ({
      id: row.id,
      clientId: row.client_id,
      clientName: row.client_name,
      clientNameState: row.client_name?.trim() ? 'ok' : 'no-name',
      coachName: row.coach_name,
      planName: row.plan_name,
      priceCents: row.price_cents === null ? null : Number(row.price_cents),
      currency: row.currency,
      intervalMonths: row.interval_months,
      receiptPath: row.receipt_url ?? '',
      uploadedAt: row.created_at,
      createdAt: row.created_at,
      status: row.status,
      reviewedAt: row.reviewed_at,
      reviewerName: row.reviewed_by_name,
      reviewNote: row.review_note,
    })),
  };
}

/**
 * Approve or refuse one receipt.
 *
 * The API decides: approving activates the subscription and books the payment in
 * one place, and a refusal keeps the note. What comes back is the decision the
 * API recorded, not the one this file asked for.
 */
export async function reviewReceipt(params: {
  subscriptionId: string;
  reviewerId: string;
  decision: ReviewDecision;
  note: string | null;
}): Promise<ReviewDecision> {
  const path: ApiPathFilled = `/api/v1/admin/subscriptions/${params.subscriptionId}/${params.decision === 'active' ? 'approve' : 'reject'}`;
  const result =
    params.decision === 'active'
      ? await api.post<{ status?: string }>(path)
      : await api.post<{ status?: string }>(path, { reason: params.note ?? undefined });
  return result.status === 'rejected' ? 'rejected' : params.decision;
}
