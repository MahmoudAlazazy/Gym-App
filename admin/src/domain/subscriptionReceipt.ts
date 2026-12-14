import type { SubscriptionStatus } from '../lib/database.types';
import { t, tt } from '../lib/copy';

export type ReviewDecision = 'active' | 'rejected';

/** Why a client's name may be missing, so the screen never guesses. */
export type NameState = 'ok' | 'no-name' | 'unreadable';

/**
 * One subscription that had a receipt to judge: a client transferred the money
 * and uploaded a picture, so the row carries the object name in the private
 * `receipts` bucket. Pending rows are the queue; active and rejected rows are
 * the history, and they keep the reviewer, the date and the note.
 */
export interface PendingReceipt {
  id: string;
  clientId: string;
  clientName: string | null;
  clientNameState: NameState;
  coachName: string | null;
  planName: string | null;
  priceCents: number | null;
  currency: string | null;
  intervalMonths: number | null;
  receiptPath: string;
  uploadedAt: string | null;
  createdAt: string;
  status: SubscriptionStatus;
  reviewedAt: string | null;
  reviewerName: string | null;
  reviewNote: string | null;
}

/** The filter the queue runs in. null is every receipt, decided or not. */
export type ReceiptFilter = 'pending' | 'active' | 'rejected' | null;

export const DECISION_LABELS: Record<ReviewDecision, string> = {
  get active() {
    return t('مقبول');
  },
  get rejected() {
    return t('مرفوض');
  },
};

export function tierLabel(row: Pick<PendingReceipt, 'planName' | 'intervalMonths'>): string {
  if (!row.planName) return t('الخطة غير معروفة');
  const months = row.intervalMonths;
  if (months === null) return row.planName;
  return months === 1 ? tt`${row.planName} · كل شهر` : tt`${row.planName} · كل ${months} شهور`;
}
