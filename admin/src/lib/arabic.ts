/**
 * Counting, in both languages.
 *
 * Arabic does not take a plural after a number the way English does: one noun
 * has a dual, three to ten take a plural, and eleven and up take a singular
 * accusative. Printing "8 حساب" instead of "8 حسابات" is the kind of thing an
 * Arabic reader notices before anything else, so every count in the console goes
 * through here. English goes through the same door: "1 client", "8 clients".
 */
import { getCopyLocale } from './copy';

export type CountAdjective = {
  /** "حساب واحد" - the phrase for exactly one. */
  one: string;
  /** "حسابان" - the dual, which carries no digit of its own. */
  two: string;
  /** The plural used after 3 to 10, without the number: "حسابات". */
  few: string;
  /** The singular accusative used after 11 and up, without the number: "حسابًا". */
  many: string;
  /** The same adjective in English, which puts it before the noun: "new". */
  en?: string;
};

export type CountForms = CountAdjective;

export const COUNT_FORMS = {
  client: { one: 'عميل واحد', two: 'عميلان', few: 'عملاء', many: 'عميلًا' },
  coach: { one: 'مدرب واحد', two: 'مدربان', few: 'مدربين', many: 'مدربًا' },
  account: { one: 'حساب واحد', two: 'حسابان', few: 'حسابات', many: 'حسابًا' },
  subscription: { one: 'اشتراك واحد', two: 'اشتراكان', few: 'اشتراكات', many: 'اشتراكًا' },
  payment: { one: 'دفعة واحدة', two: 'دفعتان', few: 'دفعات', many: 'دفعة' },
  message: { one: 'رسالة واحدة', two: 'رسالتان', few: 'رسائل', many: 'رسالة' },
  plan: { one: 'خطة واحدة', two: 'خطتان', few: 'خطط', many: 'خطة' },
  application: { one: 'طلب واحد', two: 'طلبان', few: 'طلبات', many: 'طلبًا' },
  receipt: { one: 'إيصال واحد', two: 'إيصالان', few: 'إيصالات', many: 'إيصالًا' },
  review: { one: 'تقييم واحد', two: 'تقييمان', few: 'تقييمات', many: 'تقييمًا' },
  day: { one: 'يوم واحد', two: 'يومان', few: 'أيام', many: 'يومًا' },
} as const satisfies Record<string, CountForms>;

export type CountKind = keyof typeof COUNT_FORMS;

/** The same nouns in English, where a count is a number and a plural. */
const NOUNS_EN: Record<CountKind, { one: string; many: string }> = {
  client: { one: 'client', many: 'clients' },
  coach: { one: 'coach', many: 'coaches' },
  account: { one: 'account', many: 'accounts' },
  subscription: { one: 'subscription', many: 'subscriptions' },
  payment: { one: 'payment', many: 'payments' },
  message: { one: 'message', many: 'messages' },
  plan: { one: 'plan', many: 'plans' },
  application: { one: 'application', many: 'applications' },
  receipt: { one: 'receipt', many: 'receipts' },
  review: { one: 'review', many: 'reviews' },
  day: { one: 'day', many: 'days' },
};

/** "8 حسابات" / "حسابان" / "11 حسابًا" / "حساب واحد" / "0 حساب" / "8 clients". */
export function counted(n: number, kind: CountKind, adjective?: CountAdjective): string {
  const value = Math.abs(Math.trunc(n));

  if (getCopyLocale() === 'en') {
    const noun = NOUNS_EN[kind];
    const word = value === 1 ? noun.one : noun.many;
    return `${value} ${adjective?.en ? `${adjective.en} ` : ''}${word}`;
  }

  const forms = COUNT_FORMS[kind] as CountForms;
  if (value === 1) return adjective ? `${forms.one} ${adjective.one}` : forms.one;
  if (value === 2) return adjective ? `${forms.two} ${adjective.two}` : forms.two;
  if (value === 0) return `0 ${forms.many}`;
  if (value <= 10) return `${value} ${forms.few}${adjective ? ` ${adjective.few}` : ''}`;
  return `${value} ${forms.many}${adjective ? ` ${adjective.many}` : ''}`;
}

/**
 * A number range, kept left to right inside a right-to-left line.
 *
 * The characters are the Unicode isolates (LRI/PDI): without them "1–8" in an
 * Arabic sentence comes out as "8–1", which reads as a wrong range rather than
 * a rendering quirk. English needs none of that: the line already runs that way.
 */
export function rangeIsolated(first: number, last: number): string {
  return `\u2066${first}–${last}\u2069`;
}

/** "1–8 من 8 عملاء" / "1–8 of 8 clients". */
export function rangeOfTotal(first: number, last: number, total: number, kind: CountKind): string {
  if (getCopyLocale() === 'en') return `${first}–${last} of ${counted(total, kind)}`;
  return `${rangeIsolated(first, last)} من ${counted(total, kind)}`;
}
