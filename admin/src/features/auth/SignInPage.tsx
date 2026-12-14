import { useState, type FormEvent } from 'react';
import { Navigate, useLocation } from 'react-router-dom';
import { useAuth } from '../../app/AuthProvider';
import { signIn } from '../../data/auth';
import { BrandLockup } from '../../ui/Brand';
import { Button } from '../../ui/Button';
import { Field, Input } from '../../ui/Field';
import { LanguageSwitch } from '../../ui/LanguageSwitch';
import { t } from '../../lib/copy';
import { useLocale } from '../../lib/locale';
import { cn } from '../../lib/cn';

export default function SignInPage() {
  const { status, reload } = useAuth();
  const { locale } = useLocale();
  const location = useLocation();
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);

  if (status === 'signedIn') {
    const from = (location.state as { from?: string } | null)?.from;
    return <Navigate to={from ?? '/clients'} replace />;
  }

  async function onSubmit(event: FormEvent) {
    event.preventDefault();
    setBusy(true);
    setError(null);
    try {
      await signIn(email, password);
      // A session the API refuses straight after the password was accepted is
      // still a failed sign-in, and saying so beats a spinner that never ends.
      if (await reload()) return;
      setError(t('تم الدخول، لكن الجلسة لم تُفتح. جرّب مرة أخرى.'));
      setBusy(false);
    } catch (cause) {
      setError(cause instanceof Error ? cause.message : t('تسجيل الدخول فشل.'));
      setBusy(false);
    }
  }

  return (
    <div className="grid min-h-screen lg:grid-cols-[1.1fr_1fr]">
      <div className="relative hidden flex-col justify-between border-r border-hairline bg-gradient-to-b from-[#0d0d0d] to-[#050505] p-10 lg:flex">
        <BrandLockup iconSize={56} size="lg" />
        <div>
          <p className="label text-red">{t('لوحة المنصة')}</p>
          <h1 className={cn('hero-title mt-3 text-fg', locale === 'ar' ? 'text-[44px]' : 'text-[76px]')}>
            {t('أدر المنصة')}
          </h1>
          <span aria-hidden className="rule-red mt-5" />
          <p className="mt-5 max-w-sm text-sm leading-relaxed text-fg-secondary">
            {t('كل مدرب، وكل عميل، وكل اشتراك، وكل دفعة مسجّلة على المنصة. من نفس المشروع الذي يعمل عليه التطبيق.')}
          </p>
        </div>
        <p className="text-xs text-fg-dim">{t('للأدمن فقط.')}</p>
      </div>

      <div className="flex items-center justify-center px-6 py-14">
        <form onSubmit={onSubmit} className="surface-raised rounded-card w-full max-w-sm px-6 py-7">
          <div className="mb-6 flex items-center justify-between lg:hidden">
            <BrandLockup iconSize={32} />
            <LanguageSwitch />
          </div>
          <div className="mb-6 hidden justify-end lg:flex">
            <LanguageSwitch />
          </div>
          <p className="label text-red">{t('تسجيل الدخول')}</p>
          <h2 className="display-title mt-2 text-4xl text-fg">{t('دخول الأدمن')}</h2>
          <span aria-hidden className="rule-red mt-3" />

          <div className="mt-8 space-y-4">
            <Field label={t('البريد الإلكتروني')} htmlFor="email">
              <Input
                id="email"
                type="email"
                autoComplete="email"
                required
                value={email}
                onChange={(event) => setEmail(event.target.value)}
                placeholder="you@example.com"
              />
            </Field>
            <Field label={t('كلمة السر')} htmlFor="password">
              <Input
                id="password"
                type="password"
                autoComplete="current-password"
                required
                value={password}
                onChange={(event) => setPassword(event.target.value)}
                placeholder="••••••••"
              />
            </Field>
          </div>

          {error ? (
            <p role="alert" className="mt-4 rounded-xl border border-red/40 bg-red/10 px-3.5 py-2.5 text-[13px] text-red">
              {error}
            </p>
          ) : null}

          <Button type="submit" className="mt-6 w-full" loading={busy} disabled={email.length === 0 || password.length === 0}>
            {t('دخول')}
          </Button>

          <p className="mt-6 text-xs leading-relaxed text-fg-dim">
            {t('حساب العميل أو المدرب مرفوض هنا. الكونسول يقرأ المدفوعات وكل حساب على المنصة، فلا يفتحه إلا حساب أدمن.')}
          </p>
        </form>
      </div>
    </div>
  );
}
