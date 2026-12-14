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
  lose_weight: 'Lose weight',
  build_muscle: 'Build muscle',
  get_in_shape: 'Get in shape',
  general_fitness: 'General fitness',
};

export function displayName(name: string | null): string {
  const trimmed = name?.trim() ?? '';
  return trimmed.length > 0 ? trimmed : 'Unnamed';
}
