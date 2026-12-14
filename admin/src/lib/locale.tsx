import { createContext, useCallback, useContext, useEffect, useMemo, useState, type ReactNode } from 'react';
import { documentTitle, readStoredLocale, setCopyLocale, storeLocale, type Locale } from './copy';

interface LocaleValue {
  locale: Locale;
  setLocale: (locale: Locale) => void;
}

const LocaleContext = createContext<LocaleValue | null>(null);

/** One place decides what the document says about itself. */
function applyToDocument(locale: Locale): void {
  const root = document.documentElement;
  root.lang = locale;
  root.dir = locale === 'ar' ? 'rtl' : 'ltr';
  document.title = documentTitle(locale);
}

/**
 * The language the console is in.
 *
 * The stored choice is applied before the first render, so the first paint is
 * already in the right language and direction, and a switch re-renders every
 * screen in one pass instead of leaving half the page in the other language.
 */
export function LocaleProvider({ children }: { children: ReactNode }) {
  const [locale, setLocaleState] = useState<Locale>(() => {
    const stored = readStoredLocale();
    setCopyLocale(stored);
    return stored;
  });

  useEffect(() => {
    applyToDocument(locale);
  }, [locale]);

  const setLocale = useCallback((next: Locale) => {
    // Before the re-render, so the strings this render produces are already in
    // the language the person just picked.
    setCopyLocale(next);
    storeLocale(next);
    applyToDocument(next);
    setLocaleState(next);
  }, []);

  const value = useMemo(() => ({ locale, setLocale }), [locale, setLocale]);

  return (
    <LocaleContext.Provider value={value}>
      {/* Keyed on the locale: a switch remounts the screens, so nothing keeps a
          label or a direction from the previous language. */}
      <div key={locale} className="contents">
        {children}
      </div>
    </LocaleContext.Provider>
  );
}

export function useLocale(): LocaleValue {
  const value = useContext(LocaleContext);
  if (!value) throw new Error('useLocale must be used inside LocaleProvider');
  return value;
}
