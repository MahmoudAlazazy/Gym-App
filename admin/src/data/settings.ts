import type { CommissionBasis } from '../lib/database.types';
import type { PlatformSettings } from '../domain/settings';
import { supabase } from '../lib/supabase';

export type SettingsRead =
  | { status: 'ok'; settings: PlatformSettings }
  | { status: 'missing-table' }
  | { status: 'no-row' }
  | { status: 'denied'; message: string };

function isMissingTable(code: string | undefined): boolean {
  return code === 'PGRST205' || code === '42P01';
}

/** The one settings row. A missing table or an invisible row is reported, not defaulted. */
export async function readSettings(): Promise<SettingsRead> {
  const { data, error } = await supabase()
    .from('platform_settings')
    .select(
      'id, commission_percent_coach_subscription, commission_percent_client_payment, commission_basis, updated_at, updated_by' as const,
    )
    .eq('id', 'platform')
    .maybeSingle();

  if (error) {
    if (isMissingTable(error.code)) return { status: 'missing-table' };
    return { status: 'denied', message: error.message };
  }
  if (!data) return { status: 'no-row' };

  return {
    status: 'ok',
    settings: {
      commissionPercentCoachSubscription: data.commission_percent_coach_subscription,
      commissionPercentClientPayment: data.commission_percent_client_payment,
      commissionBasis: data.commission_basis,
      updatedAt: data.updated_at,
      updatedBy: data.updated_by,
    },
  };
}

export async function saveSettings(input: {
  percentCoachSubscription: number | null;
  percentClientPayment: number | null;
  basis: CommissionBasis | null;
  adminId: string;
}): Promise<void> {
  // .select() so the write reports the rows it touched: an update that matches
  // no row is not a save, and the screen must not say it is.
  const { data, error } = await supabase()
    .from('platform_settings')
    .update({
      commission_percent_coach_subscription: input.percentCoachSubscription,
      commission_percent_client_payment: input.percentClientPayment,
      commission_basis: input.basis,
      updated_at: new Date().toISOString(),
      updated_by: input.adminId,
    })
    .eq('id', 'platform')
    .select('id');
  if (error) throw new Error(error.message);
  if (!data || data.length === 0) {
    throw new Error('platform_settings has no row with id = platform, so nothing was saved.');
  }
}
