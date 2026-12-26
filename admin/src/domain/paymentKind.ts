import { t } from '../lib/copy';

/**
 * The three streams money comes in on.
 *
 * A client pays a coach: the only shared stream, and the only one a commission
 * touches. A coach pays the platform for his own subscription, and a client
 * with no coach pays the platform for his own plan: both are the platform's in
 * full. The API is the authority on the split; this file only previews it while
 * the admin is still typing the amount.
 */
export type PaymentKind = 'client_payment' | 'coach_subscription' | 'client_platform';

export const PAYMENT_KINDS: PaymentKind[] = ['client_payment', 'coach_subscription', 'client_platform'];

export const PAYMENT_KIND_LABELS: Record<PaymentKind, string> = {
  get client_payment() {
    return t('عميل ← مدرب');
  },
  get coach_subscription() {
    return t('مدرب ← المنصة');
  },
  get client_platform() {
    return t('عميل ← المنصة');
  },
};

export const PAYMENT_KIND_HINTS: Record<PaymentKind, string> = {
  get client_payment() {
    return t('الوحيد اللي بتتخصم منه العمولة');
  },
  get coach_subscription() {
    return t('اشتراك المدرب، للمنصة بالكامل');
  },
  get client_platform() {
    return t('عميل من غير مدرب، للمنصة بالكامل');
  },
};

export interface KindSplit {
  platformCents: number;
  coachCents: number;
  /** The rate applied, or null when this stream is the platform's in full. */
  percent: number | null;
}

/** What the platform keeps on this kind of money, before the API answers. */
export function splitForKind(kind: PaymentKind, amountCents: number, clientPaymentPercent: number | null): KindSplit {
  if (kind !== 'client_payment') return { platformCents: amountCents, coachCents: 0, percent: null };
  if (clientPaymentPercent === null) return { platformCents: 0, coachCents: amountCents, percent: null };
  const platformCents = Math.round((amountCents * clientPaymentPercent) / 100);
  return { platformCents, coachCents: amountCents - platformCents, percent: clientPaymentPercent };
}
