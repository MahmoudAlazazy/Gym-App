import type { CommissionBasis } from '../lib/database.types';
import type { PlatformSettings } from '../domain/settings';
import { api } from '../lib/api';

export type SettingsRead =
  | { status: 'ok'; settings: PlatformSettings }
  | { status: 'missing-table' }
  | { status: 'no-row' }
  | { status: 'denied'; message: string };

interface ApiSettings {
  settings: { key: string; value: unknown; updated_at: string }[];
  commission: { coach_subscription_percent: number; client_payment_percent: number };
}

/**
 * The platform's rates, from the API.
 *
 * The API keeps one commission object, so there is no separate "basis" choice to
 * read: the screen shows the two percentages and says the basis is fixed.
 */
export async function readSettings(): Promise<SettingsRead> {
  try {
    const data = await api.get<ApiSettings>('/api/v1/admin/settings');
    const row = data.settings.find((entry) => entry.key === 'commission');
    return {
      status: 'ok',
      settings: {
        commissionPercentCoachSubscription: data.commission.coach_subscription_percent,
        commissionPercentClientPayment: data.commission.client_payment_percent,
        commissionBasis: 'per_payment' as CommissionBasis,
        updatedAt: row?.updated_at ?? new Date().toISOString(),
        updatedBy: null,
      },
    };
  } catch (error) {
    return { status: 'denied', message: (error as Error).message };
  }
}

export async function saveSettings(input: {
  percentCoachSubscription: number | null;
  percentClientPayment: number | null;
  basis: CommissionBasis | null;
  adminId: string;
}): Promise<void> {
  const body: { coach_subscription_percent?: number; client_payment_percent?: number } = {};
  if (input.percentCoachSubscription !== null) body.coach_subscription_percent = input.percentCoachSubscription;
  if (input.percentClientPayment !== null) body.client_payment_percent = input.percentClientPayment;
  if (Object.keys(body).length === 0) throw new Error('Nothing to save: both rates are empty.');
  await api.put('/api/v1/admin/settings/commission', body);
}
