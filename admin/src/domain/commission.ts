import type { CommissionBasis } from '../lib/database.types';
import { t, tt } from '../lib/copy';

/**
 * The platform's cut. There are two rates, one per kind of money, and the basis
 * says which kinds apply. The model is not settled yet, so this file is the only
 * place that decides how a cut is worked out, and it refuses to invent anything:
 * when the rate for the kind being shown is null, or the basis does not cover it,
 * the answer is a reason, never a zero.
 */

export type CommissionKind = 'coach_subscription' | 'client_payment';

export interface CommissionConfig {
  percentCoachSubscription: number | null;
  percentClientPayment: number | null;
  basis: CommissionBasis | null;
}

export type CommissionOutcome =
  | { ok: true; amountCents: number; netCents: number; percent: number }
  | { ok: false; reason: 'no-rate' | 'no-basis' | 'basis-mismatch' };

export const BASIS_LABELS: Record<CommissionBasis, string> = {
  get coach_subscription() {
    return t('على اشتراك المدرب فقط');
  },
  get client_payment() {
    return t('على دفع العميل فقط');
  },
  get both() {
    return t('على الاتنين');
  },
};

export const KIND_LABELS: Record<CommissionKind, string> = {
  get coach_subscription() {
    return t('اشتراك المدرب');
  },
  get client_payment() {
    return t('دفع العميل');
  },
};

/** The rate that applies to this kind of money, or null when none is set. */
export function rateFor(config: CommissionConfig, kind: CommissionKind): number | null {
  return kind === 'coach_subscription' ? config.percentCoachSubscription : config.percentClientPayment;
}

export function commissionCovers(config: CommissionConfig, kind: CommissionKind): boolean {
  if (config.basis === null) return false;
  return config.basis === 'both' || config.basis === kind;
}

export function commission(config: CommissionConfig, kind: CommissionKind, grossCents: number): CommissionOutcome {
  if (config.basis === null) return { ok: false, reason: 'no-basis' };
  if (!commissionCovers(config, kind)) return { ok: false, reason: 'basis-mismatch' };

  const percent = rateFor(config, kind);
  if (percent === null) return { ok: false, reason: 'no-rate' };

  const amountCents = Math.round((grossCents * percent) / 100);
  return { ok: true, amountCents, netCents: grossCents - amountCents, percent };
}

export function commissionReason(reason: 'no-rate' | 'no-basis' | 'basis-mismatch', kind?: CommissionKind): string {
  switch (reason) {
    case 'no-rate':
      return kind ? tt`لا يوجد نسبة محددة لـ${KIND_LABELS[kind]}` : t('لا يوجد نسبة محددة');
    case 'no-basis':
      return t('لا يوجد أساس للعمولة');
    case 'basis-mismatch':
      return t('أساس العمولة لا يشمل هذا المبلغ');
  }
}
