import { t } from '../lib/copy';
import { cn } from '../lib/cn';
import { useLocale } from '../lib/locale';
import type { Locale } from '../lib/copy';

/**
 * The language button: two segments, the one in use marked, and the choice kept
 * in local storage so it is still the choice on the next visit.
 */
const OPTIONS: { value: Locale; label: string }[] = [
  { value: 'en', label: 'EN' },
  { value: 'ar', label: 'عربي' },
];

export function LanguageSwitch({ className }: { className?: string }) {
  const { locale, setLocale } = useLocale();

  return (
    <div
      role="group"
      aria-label={t('اللغة')}
      className={cn('inline-flex items-center gap-0.5 rounded-full border border-hairline bg-white/[0.03] p-0.5', className)}
    >
      {OPTIONS.map((option) => {
        const active = locale === option.value;
        return (
          <button
            key={option.value}
            type="button"
            onClick={() => setLocale(option.value)}
            aria-pressed={active}
            title={option.value === 'en' ? 'English' : 'العربية'}
            className={cn(
              'rounded-full px-2.5 py-1 text-[11px] font-semibold transition-colors duration-150',
              active ? 'bg-red/15 text-red' : 'text-fg-secondary hover:text-fg',
            )}
          >
            {option.label}
          </button>
        );
      })}
    </div>
  );
}
