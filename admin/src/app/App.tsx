import { lazy, Suspense } from 'react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { BrowserRouter, Navigate, Route, Routes } from 'react-router-dom';
import { AuthProvider } from './AuthProvider';
import { AppShell } from './AppShell';
import { BootScreen, PageSkeleton } from './BootScreen';
import { ConfigMissing } from './ConfigMissing';
import { RequireAdmin } from './RequireAdmin';
import { hasSupabaseConfig } from '../lib/supabase';
import { EmptyState } from '../ui/EmptyState';

const SignInPage = lazy(() => import('../features/auth/SignInPage'));
const OverviewPage = lazy(() => import('../features/overview/OverviewPage'));
const CoachesPage = lazy(() => import('../features/coaches/CoachesPage'));
const ClientsPage = lazy(() => import('../features/clients/ClientsPage'));
const MoneyPage = lazy(() => import('../features/money/MoneyPage'));
const ApplicationsPage = lazy(() => import('../features/applications/ApplicationsPage'));
const SubscriptionReceiptsPage = lazy(() => import('../features/receipts/SubscriptionReceiptsPage'));
const SettingsPage = lazy(() => import('../features/settings/SettingsPage'));

const queryClient = new QueryClient({
  defaultOptions: {
    queries: { staleTime: 30_000, retry: 1, refetchOnWindowFocus: false },
  },
});

function page(node: React.ReactNode) {
  return <Suspense fallback={<PageSkeleton />}>{node}</Suspense>;
}

export function App() {
  if (!hasSupabaseConfig) return <ConfigMissing />;

  return (
    <QueryClientProvider client={queryClient}>
      <AuthProvider>
        <BrowserRouter>
          <Routes>
            <Route
              path="/signin"
              element={
                <Suspense fallback={<BootScreen />}>
                  <SignInPage />
                </Suspense>
              }
            />
            <Route element={<RequireAdmin />}>
              <Route element={<AppShell />}>
                <Route index element={<Navigate to="/overview" replace />} />
                <Route path="/overview" element={page(<OverviewPage />)} />
                <Route path="/coaches" element={page(<CoachesPage />)} />
                <Route path="/clients" element={page(<ClientsPage />)} />
                <Route path="/money" element={page(<MoneyPage />)} />
                <Route path="/applications" element={page(<ApplicationsPage />)} />
                <Route path="/receipts" element={page(<SubscriptionReceiptsPage />)} />
                <Route path="/settings" element={page(<SettingsPage />)} />
                <Route path="*" element={<EmptyState title="Nothing here" body="That page does not exist in the console." />} />
              </Route>
            </Route>
          </Routes>
        </BrowserRouter>
      </AuthProvider>
    </QueryClientProvider>
  );
}
