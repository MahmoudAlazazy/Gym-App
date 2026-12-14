/**
 * Dates and numbers, in Arabic, with Latin digits.
 *
 * The two apps print Latin digits (prices read "EGP 1,500"), so the console does
 * the same: Arabic words, Arabic month names, and the digits everyone in Egypt
 * actually reads. `ar-EG-u-nu-latn` is what does it.
 */
const LOCALE = 'ar-EG-u-nu-latn';
const DATE = new Intl.DateTimeFormat(LOCALE, { weekday: 'short', day: 'numeric', month: 'short', year: 'numeric' });
const SHORT_DATE = new Intl.DateTimeFormat(LOCALE, { day: 'numeric', month: 'short' });
const TIME = new Intl.DateTimeFormat(LOCALE, { hour: '2-digit', minute: '2-digit' });

/** A date-only column ("2026-12-14") is read as a local calendar day, not UTC. */
export function parseDateOnly(value: string): Date {
  return new Date(`${value}T00:00:00`);
}

export function formatDay(value: string | null): string {
  if (!value) return '—';
  return DATE.format(parseDateOnly(value.slice(0, 10)));
}

export function formatShortDay(value: string | null): string {
  if (!value) return '—';
  return SHORT_DATE.format(parseDateOnly(value.slice(0, 10)));
}

export function formatTimestamp(value: string | null): string {
  if (!value) return '—';
  const date = new Date(value);
  return `${DATE.format(date)}، ${TIME.format(date)}`;
}

/** "اليوم"، "أمس"، "قبل 3 أيام": how long ago, in words. */
export function relativeDay(value: string | null): string {
  if (!value) return 'أبدًا';
  const then = new Date(value);
  const days = Math.floor((Date.now() - then.getTime()) / 86_400_000);
  if (days <= 0) return 'اليوم';
  if (days === 1) return 'أمس';
  if (days < 30) return `قبل ${days} أيام`;
  const months = Math.floor(days / 30);
  return months === 1 ? 'قبل شهر' : `قبل ${months} شهور`;
}

export function formatKg(value: number): string {
  return `${new Intl.NumberFormat(LOCALE, { maximumFractionDigits: 1 }).format(value)} كجم`;
}

export function formatWeight(value: number | null): string {
  if (value === null) return '—';
  return new Intl.NumberFormat(LOCALE, { maximumFractionDigits: 2 }).format(value);
}

export function todayIso(): string {
  const now = new Date();
  const local = new Date(now.getTime() - now.getTimezoneOffset() * 60_000);
  return local.toISOString().slice(0, 10);
}
