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
        // No settings row means nobody has ever saved a rate: the screen says
        // that instead of printing the moment the page happened to load as if
        // it were the moment money was last changed.
        updatedAt: row?.updated_at ?? null,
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
  // The basis is always in the body, so counting keys could never be zero: the
  // guard that looked like protection never fired. A save with no rate and no
  // basis is what it should have refused.
  if (input.percentCoachSubscription === null && input.percentClientPayment === null && input.basis === null) {
    throw new Error('Nothing to save: both rates are empty and no basis is chosen.');
  }
  await api.put('/api/v1/admin/settings/commission', body);
}
