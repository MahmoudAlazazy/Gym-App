import type { GoalValue, SubscriptionStatus } from '../lib/database.types';

export interface AdminClientRow {
  id: string;
  name: string;
  coachName: string | null;
  subscriptionStatus: SubscriptionStatus | null;
  planName: string | null;
  goal: GoalValue | null;
  goalComplete: boolean;
  joinedAt: string;
}

export const GOAL_LABELS: Record<GoalValue, string> = {
  lose_weight: 'خسارة وزن',
  build_muscle: 'بناء عضل',
  get_in_shape: 'شد الجسم',
  general_fitness: 'لياقة عامة',
};

export const STATUS_LABELS: Record<SubscriptionStatus, string> = {
  pending: 'تحت المراجعة',
  active: 'نشط',
  past_due: 'متأخر',
  canceled: 'ملغي',
  expired: 'منتهي',
  rejected: 'مرفوض',
};

export function displayName(name: string | null): string {
  const trimmed = name?.trim() ?? '';
  return trimmed.length > 0 ? trimmed : 'من غير اسم';
}
