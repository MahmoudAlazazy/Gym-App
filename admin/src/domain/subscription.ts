import type { SubscriptionStatus } from '../lib/database.types';
import { t, tt } from '../lib/copy';

export interface SubscriptionRow {
  id: string;
  clientId: string;
  clientName: string | null;
  coachId: string;
  coachName: string | null;
  planName: string | null;
  priceCents: number | null;
  currency: string | null;
  intervalMonths: number | null;
  status: SubscriptionStatus;
  startedAt: string | null;
  periodEnd: string | null;
  createdAt: string;
}

export const SUBSCRIPTION_STATUS_LABELS: Record<SubscriptionStatus, string> = {
  get pending() {
    return t('تحت المراجعة');
  },
  get active() {
    return t('نشط');
  },
  get past_due() {
    return t('متأخر');
  },
  get canceled() {
    return t('ملغي');
  },
  get expired() {
    return t('منتهي');
  },
  get rejected() {
    return t('مرفوض');
  },
};

export const SUBSCRIPTION_STATUS_TONE: Record<SubscriptionStatus, 'neutral' | 'red' | 'green' | 'gold'> = {
  pending: 'gold',
  active: 'green',
  past_due: 'gold',
  canceled: 'neutral',
  expired: 'neutral',
  rejected: 'red',
};

/** "باقي 12 يوم" / "اكتمل من 3 أيام", from the period end the record carries. */
export function periodLabel(periodEnd: string | null): string {
  if (!periodEnd) return t('لا يوجد تاريخ انتهاء على السجل');
  const end = new Date(periodEnd);
  const days = Math.ceil((end.getTime() - Date.now()) / 86_400_000);
  if (days > 1) return tt`باقي ${days} يوم`;
  if (days === 1) return t('باقي يوم');
  if (days === 0) return t('بينتهي اليوم');
  return tt`اكتمل من ${Math.abs(days)} يوم`;
}

/** Payment states as the console says them. The database stores English. */
export const PAYMENT_STATUS_LABELS: Record<string, string> = {
  get paid() {
    return t('مدفوعة');
  },
  get pending() {
    return t('بانتظار الدفع');
  },
  get failed() {
    return t('فاشلة');
  },
  get refunded() {
    return t('مُستردة');
  },
};
