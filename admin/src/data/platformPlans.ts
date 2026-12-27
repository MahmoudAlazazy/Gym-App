import { api } from '../lib/api';
import { t } from '../lib/copy';

/** A plan the platform itself sells. It belongs to no coach. */
export interface PlatformPlan {
  id: string;
  audience: 'client' | 'platform_coach';
  name: string;
  nameAr: string | null;
  description: string | null;
  priceCents: number;
  intervalMonths: number;
  features: string[];
  featuresAr: string[];
  isActive: boolean;
  subscribers: number;
}

interface ApiPlan {
  id: string;
  audience: 'client' | 'platform_coach';
  name: string;
  name_ar: string | null;
  description: string | null;
  price_cents: string | number;
  interval_months: number;
  features: string[] | null;
  features_ar: string[] | null;
  is_active: boolean;
  subscribers?: number;
}

const map = (row: ApiPlan): PlatformPlan => ({
  id: row.id,
  audience: row.audience,
  name: row.name,
  nameAr: row.name_ar,
  description: row.description,
  priceCents: Number(row.price_cents),
  intervalMonths: Number(row.interval_months),
  features: row.features ?? [],
  featuresAr: row.features_ar ?? [],
  isActive: row.is_active,
  subscribers: Number(row.subscribers ?? 0),
});

export async function listPlatformPlans(audience: 'client' | 'platform_coach'): Promise<PlatformPlan[]> {
  const data = await api.get<{ items: ApiPlan[] }>(`/api/v1/admin/platform-plans?audience=${audience}`);
  return data.items.map(map);
}

export interface PlanInput {
  audience: 'client' | 'platform_coach';
  name: string;
  nameAr: string | null;
  priceCents: number;
  intervalMonths: number;
  features: string[];
  featuresAr: string[];
  isActive: boolean;
}

export async function createPlatformPlan(input: PlanInput): Promise<void> {
  await api.post('/api/v1/admin/platform-plans', {
    audience: input.audience,
    name: input.name,
    name_ar: input.nameAr ?? undefined,
    price_cents: input.priceCents,
    interval_months: input.intervalMonths,
    features: input.features,
    features_ar: input.featuresAr,
    is_active: input.isActive,
  });
}

export async function updatePlatformPlan(id: string, input: Partial<PlanInput>): Promise<void> {
  await api.patch(`/api/v1/admin/platform-plans/${id}`, {
    name: input.name,
    name_ar: input.nameAr,
    price_cents: input.priceCents,
    interval_months: input.intervalMonths,
    features: input.features,
    features_ar: input.featuresAr,
    is_active: input.isActive,
  });
}

/** The trial a client with no coach gets, before he buys a plan. */
export async function readTrialDays(): Promise<number> {
  const data = await api.get<{ settings: { key: string; value: unknown }[] }>('/api/v1/admin/settings');
  const row = data.settings.find((entry) => entry.key === 'client_trial_days');
  const value = (row?.value ?? {}) as { days?: number } | number;
  const days = typeof value === 'number' ? value : value.days;
  return Number(days ?? 14);
}

export async function saveTrialDays(days: number): Promise<void> {
  await api.put('/api/v1/admin/settings/client-trial', { days });
}

/** One month to a year, the way the admin says them. */
export const DURATION_MONTHS = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12];

export const durationLabel = (months: number): string => {
  switch (months) {
    case 1:
      return t('شهر');
    case 2:
      return t('شهرين');
    case 12:
      return t('سنة');
    default:
      return `${months} ${t('شهور')}`;
  }
};
