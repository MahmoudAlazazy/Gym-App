import { cloneElement, isValidElement, lazy, Suspense, type ReactElement } from 'react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { Button } from '../ui/Button';
import { BrowserRouter, Link, Navigate, Route, Routes, useLocation } from 'react-router-dom';
import { AuthProvider } from './AuthProvider';
import { AppShell } from './AppShell';
import { ErrorBoundary } from './ErrorBoundary';
import { BootScreen, PageSkeleton } from './BootScreen';
import { ConfigMissing } from './ConfigMissing';
import { RequireRole, RequireSession } from './RequireRole';
import { hasApiConfig } from '../lib/api';
import { EmptyState } from '../ui/EmptyState';
import { ScreenHeader } from '../ui/ScreenHeader';
import { t } from '../lib/copy';
import { LocaleProvider, useLocale } from '../lib/locale';

const SignInPage = lazy(() => import('../features/auth/SignInPage'));
const OverviewPage = lazy(() => import('../features/overview/OverviewPage'));
const CoachesPage = lazy(() => import('../features/coaches/CoachesPage'));
const CoachDetailPage = lazy(() => import('../features/coaches/CoachDetailPage'));
const ClientsPage = lazy(() => import('../features/clients/ClientsPage'));
const ClientDetailPage = lazy(() => import('../features/clients/ClientDetailPage'));
const SubscriptionsPage = lazy(() => import('../features/subscriptions/SubscriptionsPage'));
const PeoplePage = lazy(() => import('../features/people/PeoplePage'));
const MoneyPage = lazy(() => import('../features/money/MoneyPage'));
const ApplicationsPage = lazy(() => import('../features/applications/ApplicationsPage'));
const PlansMembershipsPage = lazy(() => import('../features/plans/PlansMembershipsPage'));
const SubscriptionReceiptsPage = lazy(() => import('../features/receipts/SubscriptionReceiptsPage'));
const NotificationsPage = lazy(() => import('../features/notifications/NotificationsPage'));
const SettingsPage = lazy(() => import('../features/settings/SettingsPage'));
const PagesPage = lazy(() => import('../features/pages/PagesPage'));
const AuditLogPage = lazy(() => import('../features/audit/AuditLogPage'));

const queryClient = new QueryClient({
  defaultOptions: {
    queries: { staleTime: 30_000, retry: 1, refetchOnWindowFocus: false },
  },
});

/**
 * The screen, rendered again when the language changes.
 *
 * A switch used to repaint the shell and leave the page in the language it was
 * built with: React hands back the same element for a route it has already
 * rendered, and an element it has seen is one it will not render again. Cloning
 * the screen with the language as a prop makes it a new element, so every screen
 * comes back in the language just picked, with what it was holding kept.
 */
function LocalizedScreen({ children }: { children: React.ReactNode }) {
  const { locale } = useLocale();
  if (!isValidElement(children)) return <>{children}</>;
  return cloneElement(children as ReactElement<Record<string, unknown>>, { locale });
}

function page(node: React.ReactNode) {
  return (
    <Suspense fallback={<PageSkeleton />}>
      <LocalizedScreen>{node}</LocalizedScreen>
    </Suspense>
  );
}

/** A screen only an admin opens. The guard redirects; the policies do the rest. */
function admin(node: React.ReactNode) {
  return <RequireRole roles={['admin']}>{page(node)}</RequireRole>;
}

export function App() {
  if (!hasApiConfig) {
    return (
      <LocaleProvider>
        <ConfigMissing />
      </LocaleProvider>
    );
  }

  return (
    <LocaleProvider>
      <QueryClientProvider client={queryClient}>
        <AuthProvider>
        {/* Pages serves this app under /Gym-App/, so the router needs the same
            prefix the build used. BASE_URL is "/" on a plain build. */}
        <BrowserRouter basename={import.meta.env.BASE_URL.replace(/\/$/, '') || '/'}>
          <RoutedScreens />
        </BrowserRouter>
        </AuthProvider>
      </QueryClientProvider>
    </LocaleProvider>
  );
}

/**
 * The screens, behind a boundary keyed on the path.
 *
 * A screen that throws shows the boundary's apology instead of a blank page,
 * and walking to another screen resets it, so one broken page never strands him
 * on the error.
 */
function RoutedScreens() {
  const location = useLocation();
  return (
    <ErrorBoundary key={location.pathname}>
      <Routes>
            <Route
              path="/signin"
              element={
                <Suspense fallback={<BootScreen />}>
                  <SignInPage />
                </Suspense>
              }
            />
            <Route element={<RequireSession />}>
              <Route element={<AppShell />}>
                <Route index element={<Navigate to="/overview" replace />} />
                <Route path="/overview" element={page(<OverviewPage />)} />
                <Route path="/coaches" element={admin(<CoachesPage />)} />
                <Route path="/coaches/:coachId" element={admin(<CoachDetailPage />)} />
                <Route path="/clients" element={page(<ClientsPage />)} />
                <Route path="/clients/:clientId" element={page(<ClientDetailPage />)} />
                <Route path="/subscriptions" element={page(<SubscriptionsPage />)} />
                <Route path="/people" element={admin(<PeoplePage />)} />
                <Route path="/money" element={page(<MoneyPage />)} />
                <Route path="/applications" element={admin(<ApplicationsPage />)} />
                <Route path="/plans" element={admin(<PlansMembershipsPage />)} />
                <Route path="/receipts" element={admin(<SubscriptionReceiptsPage />)} />
                <Route path="/notifications" element={admin(<NotificationsPage />)} />
                <Route path="/settings" element={admin(<SettingsPage />)} />
                <Route path="/pages" element={admin(<PagesPage />)} />
                <Route path="/audit" element={admin(<AuditLogPage />)} />
                    <Route path="*" element={<NotFoundPage />} />
              </Route>
            </Route>
      </Routes>
    </ErrorBoundary>
  );
}

/** The not-found screen is the same system as every other: a header, a surface, a way back. */
function NotFoundPage() {
  return (
    <div className="space-y-6">
      <ScreenHeader
        eyebrow={t('الصفحة')}
        title={t('الصفحة دي غير موجودة')}
        subtitle={t('هذا العنوان ليس من شاشات الكونسول. كل الشاشات في القائمة الجانبية، والرئيسية أسهل طريق للرجوع.')}
      />
      <EmptyState
        icon="alert"
        title={t('لا يوجد شيء هنا')}
        body={t('لا يوجد شاشة على العنوان ده. لو وصلت ليه من لينك جوه الكونسول، يأصبح ده عيب ولازم يتصلح.')}
        action={
          <Link to="/overview">
            <Button variant="secondary">{t('رجوع للرئيسية')}</Button>
          </Link>
        }
      />
    </div>
  );
}
