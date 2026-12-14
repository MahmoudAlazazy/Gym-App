import type { GoalValue, SubscriptionStatus } from '../lib/database.types';
import { t } from '../lib/copy';

export interface AdminClientRow {
  id: string;
  name: string;
  avatarUrl: string | null;
  coachName: string | null;
  subscriptionStatus: SubscriptionStatus | null;
  planName: string | null;
  goal: GoalValue | null;
  goalComplete: boolean;
  joinedAt: string;
}

/** Read through getters, so every label follows the language at render time. */
export const GOAL_LABELS: Record<GoalValue, string> = {
  get lose_weight() {
    return t('خسارة وزن');
  },
  get build_muscle() {
    return t('بناء عضل');
  },
  get get_in_shape() {
    return t('شد الجسم');
  },
  get general_fitness() {
    return t('لياقة عامة');
  },
};

export const STATUS_LABELS: Record<SubscriptionStatus, string> = {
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

export function displayName(name: string | null): string {
  const trimmed = name?.trim() ?? '';
  return trimmed.length > 0 ? trimmed : t('من غير اسم');
}
