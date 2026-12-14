/**
 * Arabic counting and number ranges.
 *
 * Arabic does not take a plural after a number the way English does: one noun
 * has a dual, three to ten take a plural, and eleven and up take a singular
 * accusative. Printing "8 حساب" instead of "8 حسابات" is the kind of thing an
 * Arabic reader notices before anything else, so every count in the console goes
 * through here.
 */
export type CountForms = {
  /** "حساب واحد" - the phrase for exactly one. */
  one: string;
  /** "حسابان" - the dual, which carries no digit of its own. */
  two: string;
  /** The plural used after 3 to 10, without the number: "حسابات". */
  few: string;
  /** The singular accusative used after 11 and up, without the number: "حسابًا". */
  many: string;
  /** Optional adjective that has to agree: for "11 حسابًا جديدًا". */
  adjective?: { few: string; many: string; one: string; two: string };
};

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

/** "8 حسابات" / "حسابان" / "11 حسابًا" / "حساب واحد" / "0 حساب". */
export function counted(n: number, kind: CountKind, adjective?: { few: string; many: string; one: string; two: string }): string {
  const forms = COUNT_FORMS[kind] as CountForms;
  const value = Math.abs(Math.trunc(n));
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
 * a rendering quirk.
 */
export function rangeIsolated(first: number, last: number): string {
  return `\u2066${first}–${last}\u2069`;
}

/** "1–8 من 8 عملاء", with the range isolated and the noun counted. */
export function rangeOfTotal(first: number, last: number, total: number, kind: CountKind): string {
  return `${rangeIsolated(first, last)} من ${counted(total, kind)}`;
}
