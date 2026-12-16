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
  commission: { coach_subscription_percent: number; client_payment_percent: number; basis?: CommissionBasis | null };
}

/**
 * The platform's rates and the basis they apply to, from the API.
 *
 * The basis is stored with the rates: null means no admin has chosen which
 * kind of money the platform takes its cut from, so nothing is deducted.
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
        commissionBasis: data.commission.basis ?? null,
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
  const body: {
    coach_subscription_percent?: number;
    client_payment_percent?: number;
    basis?: CommissionBasis | null;
  } = {};
  if (input.percentCoachSubscription !== null) body.coach_subscription_percent = input.percentCoachSubscription;
  if (input.percentClientPayment !== null) body.client_payment_percent = input.percentClientPayment;
  body.basis = input.basis;
  if (Object.keys(body).length === 0) throw new Error('Nothing to save: both rates are empty.');
  await api.put('/api/v1/admin/settings/commission', body);
}
