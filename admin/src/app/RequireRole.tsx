import type { ReactNode } from 'react';
import { useQuery } from '@tanstack/react-query';
import { Navigate, Outlet } from 'react-router-dom';
import { fetchIdentity } from '../data/auth';
import type { Role } from '../lib/database.types';
import { BootScreen } from './BootScreen';
import { IdentityProvider, useIdentity } from './identity';
import { useAuth } from './AuthProvider';
import { Button } from '../ui/Button';
import { t, tt } from '../lib/copy';

/**
 * The door into the console, for the two roles it serves.
 *
 * Admin and coach both come in; the client role does not, because a client has
 * the app and nothing to administer. What each one can then see is decided by
 * the database's policies, not by this file: this only decides which door opens.
 */
export function RequireSession() {
  const { status, email, signOut } = useAuth();

  const identity = useQuery({
    queryKey: ['identity'],
    queryFn: fetchIdentity,
    enabled: status === 'signedIn',
    staleTime: 5 * 60_000,
  });

  if (status === 'loading') return <BootScreen />;
  if (status === 'signedOut') return <Navigate to="/signin" replace />;
  if (identity.isPending) return <BootScreen />;

  if (identity.isError) {
    return (
      <Refusal
        title={t('تعذّر التحقق')}
        body={tt`الكونسول مقدرش يقرأ بروفايل الحساب ده: ${identity.error.message}`}
        email={email}
        onSignOut={signOut}
      />
    );
  }

  if (identity.data.role !== 'admin' && identity.data.role !== 'coach') {
    return (
      <Refusal
        title={t('غير مسموح')}
        body={
          identity.data.role === null
            ? t('هذا الحساب لا يملك ملفًا شخصيًا، فلا صلاحية له. الأدمن وحده يحدد الصلاحية من قاعدة البيانات، مرة واحدة.')
            : t('الحساب ده حساب عميل. العميل بيدخل التطبيق، والكونسول للمدربين والأدمن فقط.')
        }
        email={email}
        onSignOut={signOut}
      />
    );
  }

  return (
    <IdentityProvider identity={identity.data}>
      <Outlet />
    </IdentityProvider>
  );
}

/**
 * One screen's role check. A coach who types an admin URL is sent back to the
 * overview; the screen he tried to open would have shown him nothing anyway,
 * because the rows are filtered by the policies on the tables.
 */
export function RequireRole({ roles, children }: { roles: Role[]; children: ReactNode }) {
  const identity = useIdentity();
  if (!roles.includes(identity.role ?? 'client')) return <Navigate to="/overview" replace />;
  return <>{children}</>;
}

function Refusal(props: { title: string; body: string; email: string | null; onSignOut: () => Promise<void> }) {
  return (
    <div className="flex min-h-screen items-center justify-center px-6">
      <div className="w-full max-w-md rounded-[20px] border border-hairline bg-surface p-8">
        <p className="eyebrow text-red">{t('الصلاحية')}</p>
        <h1 className="display-title mt-2 text-4xl">{props.title}</h1>
        <p className="mt-4 text-sm leading-relaxed text-fg-secondary">{props.body}</p>
        {props.email ? <p className="mt-4 text-xs text-fg-dim">{t('مسجّل دخول بـ')}{' '}{props.email}</p> : null}
        <Button className="mt-6 w-full" variant="secondary" onClick={() => void props.onSignOut()}>
          {' '}{t('تسجيل الخروج')}{' '}</Button>
      </div>
    </div>
  );
}
