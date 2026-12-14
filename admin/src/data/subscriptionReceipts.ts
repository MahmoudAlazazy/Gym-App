import { supabase } from '../lib/supabase';
import type { PendingReceipt, ReceiptFilter, ReviewDecision } from '../domain/subscriptionReceipt';
import type { SubscriptionStatus } from '../lib/database.types';

export const RECEIPTS_PAGE_SIZE = 20;

export interface ReceiptQueue {
  rows: PendingReceipt[];
  total: number;
  /** Rows across every status, so an empty filter can be told from an unreadable table. */
  totalAll: number;
}

const COLUMNS =
  'id, client_id, coach_id, plan_id, status, receipt_path, receipt_uploaded_at, reviewed_at, reviewed_by, review_note, created_at' as const;

/**
 * Subscriptions that had a receipt to judge, newest first.
 *
 * Pending rows are the queue. `active` and `rejected` are the history: the
 * decision, who made it and the note stay readable after the row leaves the
 * queue. A subscription paid by card never had a receipt, so it is excluded in
 * every filter by the receipt_path condition rather than by status.
 */
export async function listReceipts(params: { status: ReceiptFilter; page: number }): Promise<ReceiptQueue> {
  const from = params.page * RECEIPTS_PAGE_SIZE;
  let query = supabase()
    .from('subscriptions')
    .select(COLUMNS, { count: 'exact' })
    .not('receipt_path', 'is', null)
    .order('reviewed_at', { ascending: false, nullsFirst: false })
    .order('receipt_uploaded_at', { ascending: false, nullsFirst: false })
    .order('created_at', { ascending: false })
    .range(from, from + RECEIPTS_PAGE_SIZE - 1);
  if (params.status) query = query.eq('status', params.status);

  const [pageResult, allResult] = await Promise.all([
    query,
    supabase().from('subscriptions').select('*', { count: 'exact', head: true }).not('receipt_path', 'is', null),
  ]);
  if (pageResult.error) throw new Error(pageResult.error.message);
  if (allResult.error) throw new Error(allResult.error.message);

  const rows = pageResult.data ?? [];
  const clientIds = [...new Set(rows.map((row) => row.client_id))];
  const coachIds = [...new Set(rows.map((row) => row.coach_id))];
  const planIds = [...new Set(rows.map((row) => row.plan_id))];
  const reviewerIds = [...new Set(rows.map((row) => row.reviewed_by).filter((id): id is string => Boolean(id)))];

  const [clients, coaches, plans, reviewers] = await Promise.all([
    clientIds.length > 0
      ? supabase().from('profiles').select('id, full_name').in('id', clientIds)
      : Promise.resolve({ data: [], error: null }),
    coachIds.length > 0
      ? supabase().from('coaches').select('id, display_name').in('id', coachIds)
      : Promise.resolve({ data: [], error: null }),
    planIds.length > 0
      ? supabase().from('plans').select('id, name, price_cents, currency, interval_months').in('id', planIds)
      : Promise.resolve({ data: [], error: null }),
    reviewerIds.length > 0
      ? supabase().from('profiles').select('id, full_name').in('id', reviewerIds)
      : Promise.resolve({ data: [], error: null }),
  ]);

  const clientName = new Map((clients.data ?? []).map((row) => [row.id, row.full_name]));
  // A blocked or missing profile row is not the same as a profile with no name,
  // and the screen says which one it is instead of inventing a label.
  const profilesUnreadable = Boolean(clients.error);
  const coachName = new Map((coaches.data ?? []).map((row) => [row.id, row.display_name]));
  const plan = new Map((plans.data ?? []).map((row) => [row.id, row]));
  const reviewerName = new Map((reviewers.data ?? []).map((row) => [row.id, row.full_name]));

  return {
    total: pageResult.count ?? rows.length,
    totalAll: allResult.count ?? rows.length,
    rows: rows.map((row) => {
      const tier = plan.get(row.plan_id);
      const name = clientName.get(row.client_id);
      return {
        id: row.id,
        clientId: row.client_id,
        clientName: name ?? null,
        clientNameState:
          profilesUnreadable || !clientName.has(row.client_id)
            ? 'unreadable'
            : name === null || name === undefined || name.trim() === ''
              ? 'no-name'
              : 'ok',
        coachName: coachName.get(row.coach_id) ?? null,
        planName: tier?.name ?? null,
        priceCents: tier?.price_cents ?? null,
        currency: tier?.currency ?? null,
        intervalMonths: tier?.interval_months ?? null,
        receiptPath: row.receipt_path ?? '',
        uploadedAt: row.receipt_uploaded_at,
        createdAt: row.created_at,
        status: row.status as SubscriptionStatus,
        reviewedAt: row.reviewed_at,
        reviewerName: row.reviewed_by ? reviewerName.get(row.reviewed_by) ?? null : null,
        reviewNote: row.review_note,
      };
    }),
  };
}

/**
 * Approve or refuse one receipt.
 *
 * `review_subscription` is the only place a pending subscription becomes
 * active, and it checks the caller's role itself: the console's button is not
 * the security boundary. `p_reviewer` has to be the signed-in user, which is
 * why the caller passes his own id. It returns the whole subscription row, so
 * the decision is what this returns, not the payload.
 */
export async function reviewReceipt(params: {
  subscriptionId: string;
  reviewerId: string;
  decision: ReviewDecision;
  note: string | null;
}): Promise<ReviewDecision> {
  const { data, error } = await supabase().rpc('review_subscription', {
    p_subscription: params.subscriptionId,
    p_reviewer: params.reviewerId,
    p_decision: params.decision,
    p_note: params.note,
  });
  if (error) throw new Error(error.message);
  const row = data as { status?: string } | null;
  return row?.status === 'rejected' ? 'rejected' : params.decision;
}
