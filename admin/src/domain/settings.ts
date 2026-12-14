import type { CommissionBasis } from '../lib/database.types';
import type { CommissionConfig } from './commission';

export interface PlatformSettings {
  commissionPercentCoachSubscription: number | null;
  commissionPercentClientPayment: number | null;
  commissionBasis: CommissionBasis | null;
  updatedAt: string;
  updatedBy: string | null;
}

export function toCommissionConfig(settings: PlatformSettings | null): CommissionConfig {
  return {
    percentCoachSubscription: settings?.commissionPercentCoachSubscription ?? null,
    percentClientPayment: settings?.commissionPercentClientPayment ?? null,
    basis: settings?.commissionBasis ?? null,
  };
}
