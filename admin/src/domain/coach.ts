export interface CoachRow {
  id: string;
  name: string;
  avatarUrl: string | null;
  headline: string | null;
  city: string | null;
  isListed: boolean;
  appliedAt: string | null;
  clientsCount: number;
  rating: number;
  reviewsCount: number;
  /** Gross the platform has recorded for him. Null when the earnings view is unavailable. */
  grossCents: number | null;
  currency: string | null;
  paymentCount: number | null;
}

export type ListingState = 'listed' | 'hidden' | 'pending';

export function listingState(coach: Pick<CoachRow, 'isListed' | 'appliedAt'>): ListingState {
  if (coach.isListed) return 'listed';
  return coach.appliedAt ? 'hidden' : 'pending';
}
