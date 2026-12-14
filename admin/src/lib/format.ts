const DATE = new Intl.DateTimeFormat('en-GB', { weekday: 'short', day: 'numeric', month: 'short', year: 'numeric' });
const SHORT_DATE = new Intl.DateTimeFormat('en-GB', { day: 'numeric', month: 'short' });
const TIME = new Intl.DateTimeFormat('en-GB', { hour: '2-digit', minute: '2-digit' });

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
  return `${DATE.format(date)}, ${TIME.format(date)}`;
}

/** "3 days ago", for the last-logged line. */
export function relativeDay(value: string | null): string {
  if (!value) return 'never';
  const then = new Date(value);
  const days = Math.floor((Date.now() - then.getTime()) / 86_400_000);
  if (days <= 0) return 'today';
  if (days === 1) return 'yesterday';
  if (days < 30) return `${days} days ago`;
  const months = Math.floor(days / 30);
  return months === 1 ? 'a month ago' : `${months} months ago`;
}

export function formatKg(value: number): string {
  return `${new Intl.NumberFormat('en-GB', { maximumFractionDigits: 1 }).format(value)} kg`;
}

export function formatWeight(value: number | null): string {
  if (value === null) return '—';
  return new Intl.NumberFormat('en-GB', { maximumFractionDigits: 2 }).format(value);
}

export function todayIso(): string {
  const now = new Date();
  const local = new Date(now.getTime() - now.getTimezoneOffset() * 60_000);
  return local.toISOString().slice(0, 10);
}
