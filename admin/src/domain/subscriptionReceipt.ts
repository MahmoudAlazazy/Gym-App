export type ReviewDecision = 'active' | 'rejected';

/**
 * One subscription waiting for the admin: a client transferred the money and
 * uploaded a picture of the receipt, so the row carries the object name in the
 * private `receipts` bucket.
 */
/** Why a client's name may be missing, so the screen never guesses. */
export type NameState = 'ok' | 'no-name' | 'unreadable';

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
}

export const DECISION_LABELS: Record<ReviewDecision, string> = {
  active: 'Approved',
  rejected: 'Refused',
};

export function tierLabel(row: Pick<PendingReceipt, 'planName' | 'intervalMonths'>): string {
  if (!row.planName) return 'tier unknown';
  const months = row.intervalMonths;
  if (months === null) return row.planName;
  return months === 1 ? `${row.planName} · monthly` : `${row.planName} · every ${months} months`;
}
