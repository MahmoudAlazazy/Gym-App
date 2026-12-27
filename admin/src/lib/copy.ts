/**
 * Two languages, one console.
 *
 * The console was written Arabic-first, so the Arabic string is the key: every
 * literal in the screens is still the Arabic a person reads, and `t()` returns
 * that same string in Arabic and the English from the table below in English.
 * A string with no English entry falls back to its Arabic rather than to an
 * empty label, so a missed line is visible in review instead of blank on screen.
 *
 * `tt` is the same idea for a string that carries values: it turns
 * tt`باقي ${days} يوم` into the key "باقي {0} يوم", so the English entry decides
 * where the number sits in its own sentence.
 */
import { EN } from './copy.en';

export type Locale = 'en' | 'ar';

/** A fresh load opens in English. Only a stored choice changes that. */
export const DEFAULT_LOCALE: Locale = 'en';

export const LOCALE_STORAGE_KEY = 'fitclub.console.locale';

export function isLocale(value: unknown): value is Locale {
  return value === 'en' || value === 'ar';
}

/** The language this document is rendering in. */
let current: Locale = DEFAULT_LOCALE;

export function setCopyLocale(locale: Locale): void {
  current = locale;
}

export function getCopyLocale(): Locale {
  return current;
}

/** The stored choice, or English when nothing was ever chosen. */
export function readStoredLocale(): Locale {
  try {
    const stored = window.localStorage.getItem(LOCALE_STORAGE_KEY);
    return isLocale(stored) ? stored : DEFAULT_LOCALE;
  } catch {
    return DEFAULT_LOCALE;
  }
}

/** Keep the choice: a reload, a new tab and tomorrow all read it back. */
export function storeLocale(locale: Locale): void {
  try {
    window.localStorage.setItem(LOCALE_STORAGE_KEY, locale);
  } catch {
    /* A browser that refuses storage still switches language for this visit. */
  }
}

export function documentTitle(locale: Locale): string {
  return locale === 'ar' ? 'FIT CLUB | لوحة تحكم المنصة' : 'FIT CLUB | Platform console';
}

/** The Arabic source string, or its English. */
export function t(ar: string): string {
  if (current === 'ar') return ar;
  return EN[ar] ?? ar;
}

/** A string with values in it: tt`باقي ${days} يوم`. */
export function tt(strings: TemplateStringsArray, ...values: unknown[]): string {
  const key = strings.reduce(
    (whole, part, index) => whole + part + (index < strings.length - 1 ? `{${index}}` : ''),
    '',
  );
  const template = current === 'ar' ? key : EN[key] ?? key;
  return template.replace(/\{(\d+)\}/g, (match, index: string) => {
    const value = values[Number(index)];
    return value === undefined ? match : String(value);
  });
}

/** The table itself lives in copy.en.ts; it is re-exported so it can be reviewed. */
export { EN } from './copy.en';
