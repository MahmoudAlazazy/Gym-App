/**
 * Dates and numbers, in the console's language.
 *
 * The two apps print Latin digits (prices read "EGP 1,500"), so the console does
 * the same in both languages: Arabic words and Arabic month names over Latin
 * digits in Arabic, English words in English. `ar-EG-u-nu-latn` is what keeps
 * the digits Latin in the Arabic month names.
 */
import { getCopyLocale, t, tt } from './copy';

const ARABIC = 'ar-EG-u-nu-latn';
const ENGLISH = 'en-GB';

const DAY = { weekday: 'short', day: 'numeric', month: 'short', year: 'numeric' } as const;
const SHORT = { day: 'numeric', month: 'short' } as const;
const TIME = { hour: '2-digit', minute: '2-digit' } as const;

function tag(): string {
  return getCopyLocale() === 'ar' ? ARABIC : ENGLISH;
}

/** One formatter per language and shape, so a table does not build one per cell. */
const formatters = new Map<string, Intl.DateTimeFormat>();

function dateFormat(options: Intl.DateTimeFormatOptions): Intl.DateTimeFormat {
  const key = `${tag()}|${JSON.stringify(options)}`;
  const existing = formatters.get(key);
  if (existing) return existing;
  const created = new Intl.DateTimeFormat(tag(), options);
  formatters.set(key, created);
  return created;
}

/** A date-only column ("2026-12-14") is read as a local calendar day, not UTC. */
export function parseDateOnly(value: string): Date {
  return new Date(`${value}T00:00:00`);
}

export function formatDay(value: string | null): string {
  // A date the API did not send as text is a date this screen cannot read, and
  // saying so is better than throwing the whole screen away over it.
  if (!value || typeof value !== 'string') return '—';
  return dateFormat(DAY).format(parseDateOnly(value.slice(0, 10)));
}

export function formatShortDay(value: string | null): string {
  if (!value || typeof value !== 'string') return '—';
  return dateFormat(SHORT).format(parseDateOnly(value.slice(0, 10)));
}

export function formatTimestamp(value: string | null): string {
  if (!value || typeof value !== 'string') return '—';
  const date = new Date(value);
  if (Number.isNaN(date.getTime())) return '—';
  const joiner = getCopyLocale() === 'ar' ? '، ' : ', ';
  return `${dateFormat(DAY).format(date)}${joiner}${dateFormat(TIME).format(date)}`;
}

/** "اليوم"، "أمس"، "قبل 3 أيام" / "Today", "Yesterday", "3 days ago". */
export function relativeDay(value: string | null): string {
  if (!value) return t('أبدًا');
  const then = new Date(value);
  const days = Math.floor((Date.now() - then.getTime()) / 86_400_000);
  if (days <= 0) return t('اليوم');
  if (days === 1) return t('أمس');
  if (days < 30) return tt`قبل ${days} أيام`;
  const months = Math.floor(days / 30);
  return months === 1 ? t('قبل شهر') : tt`قبل ${months} شهور`;
}

export function formatKg(value: number): string {
  return `${new Intl.NumberFormat(tag(), { maximumFractionDigits: 1 }).format(value)} ${t('كجم')}`;
}

export function formatWeight(value: number | null): string {
  if (value === null) return '—';
  return new Intl.NumberFormat(tag(), { maximumFractionDigits: 2 }).format(value);
}

export function todayIso(): string {
  const now = new Date();
  const local = new Date(now.getTime() - now.getTimezoneOffset() * 60_000);
  return local.toISOString().slice(0, 10);
}
