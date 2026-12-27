import { getCopyLocale } from '../lib/copy';

const CURRENCY_SYMBOLS: Record<string, string> = { EGP: 'EGP', USD: '$', EUR: '€', GBP: '£', SAR: 'SAR', AED: 'AED' };

/** Cents in, a readable amount out. A null amount stays null, never zero. */
export function formatCents(cents: number | null, currency: string | null): string {
  if (cents === null) return '—';
  const symbol = currency ? CURRENCY_SYMBOLS[currency] ?? currency : '';
  const amount = new Intl.NumberFormat('en-GB', { maximumFractionDigits: 2 }).format(cents / 100);
  return symbol ? `${amount} ${symbol}` : amount;
}

export function sumCents(values: (number | null)[]): number {
  return values.reduce<number>((total, value) => total + (value ?? 0), 0);
}

function monthTag(): string {
  return getCopyLocale() === 'ar' ? 'ar-EG-u-nu-latn' : 'en-GB';
}

/** "December 2026" / "ديسمبر 2026" from a month view row ("2026-12-01"). */
export function formatMonth(value: string): string {
  const date = new Date(`${value.slice(0, 10)}T00:00:00`);
  return new Intl.DateTimeFormat(monthTag(), { month: 'long', year: 'numeric' }).format(date);
}

/**
 * The month alone, for an axis with no room for the year: "ديسمبر" in Arabic,
 * "Dec" in English, where a three-letter cut would otherwise collide with the
 * weekday names above it.
 */
export function formatMonthName(value: string): string {
  const date = new Date(`${value.slice(0, 10)}T00:00:00`);
  const arabic = getCopyLocale() === 'ar';
  return new Intl.DateTimeFormat(monthTag(), { month: arabic ? 'long' : 'short' }).format(date);
}

export function currentMonthIso(): string {
  const now = new Date();
  return `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, '0')}-01`;
}

export function monthStartIso(monthsAgo: number): string {
  const now = new Date();
  return `${now.getFullYear()}-${String(now.getMonth() + 1 - monthsAgo).padStart(2, '0')}-01`;
}
