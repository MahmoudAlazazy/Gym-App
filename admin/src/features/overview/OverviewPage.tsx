import { useQuery } from '@tanstack/react-query';
import { Link } from 'react-router-dom';
import { loadOverview } from '../../data/overview';
import { formatCents } from '../../domain/money';
import { commission } from '../../domain/commission';
import { EmptyState } from '../../ui/EmptyState';
import { Notice } from '../../ui/Notice';
import { ScreenHeader } from '../../ui/ScreenHeader';
import { StatCard, StatCardSkeleton } from '../../ui/StatCard';
import { Button } from '../../ui/Button';
import { Skeleton } from '../../ui/Skeleton';
import { SignupChart } from './SignupChart';

export default function OverviewPage() {
  const overview = useQuery({ queryKey: ['overview'], queryFn: loadOverview });

  if (overview.isError) {
    return (
      <EmptyState
        title="Could not read the platform"
        body={overview.error.message}
        action={
          <Button variant="secondary" onClick={() => void overview.refetch()}>
            Try again
          </Button>
        }
      />
    );
  }

  const data = overview.data;
  const revenueCommission =
    data?.revenueThisMonth ? commission(data.commission, 'client_payment', data.revenueThisMonth.grossCents) : null;

  return (
    <div className="space-y-6">
      <ScreenHeader
        eyebrow="Overview"
        title="The platform"
        subtitle="Counts come from the tables the app writes. Money comes only from payments, the one table with a real transaction amount."
      />

      <div className="grid gap-3 sm:grid-cols-2 xl:grid-cols-4">
        {!data ? (
          Array.from({ length: 4 }, (_, index) => <StatCardSkeleton key={index} />)
        ) : (
          <>
            <StatCard label="Coaches" value={data.coaches} hint={`${data.clientsCountedByCoaches} clients counted across them`} />
            <StatCard label="Clients" value={data.clients} hint="profiles with role client" />
            <StatCard
              label="Active subscriptions"
              value={data.subscriptionsLookBlocked ? 'hidden' : data.activeSubscriptions}
              tone={data.subscriptionsLookBlocked ? 'muted' : 'default'}
              hint={
                data.subscriptionsLookBlocked
                  ? 'Coaches count clients but no subscription row is readable'
                  : 'status = active'
              }
            />
            <StatCard
              label="Revenue this month"
              value={
                data.revenueUnavailable
                  ? 'not available'
                  : data.revenueThisMonth
                    ? formatCents(data.revenueThisMonth.grossCents, data.revenueThisMonth.currency)
                    : '—'
              }
              tone={data.revenueUnavailable ? 'muted' : 'default'}
              hint={
                data.revenueUnavailable === 'view-missing'
                  ? 'The revenue view is not on the project yet'
                  : data.revenueUnavailable === 'blocked'
                    ? 'The admin read policy on payments is missing'
                    : data.revenueThisMonth
                      ? `${data.revenueThisMonth.paymentCount} paid ${data.revenueThisMonth.paymentCount === 1 ? 'payment' : 'payments'}`
                      : undefined
              }
            />
          </>
        )}
      </div>

      {data?.subscriptionsLookBlocked ? (
        <Notice tone="warn" title="Subscriptions look hidden, not empty">
          Coaches report {data.clientsCountedByCoaches} clients between them, which a trigger keeps in step with active subscriptions, but
          this admin account can read {data.activeSubscriptions} subscription rows. That is the signature of a missing admin policy rather
          than a platform with no subscribers. Run <code className="rounded bg-white/5 px-1.5 py-0.5">supabase/19-admin-console.sql</code>.
        </Notice>
      ) : null}

      {data?.settingsIssue ? (
        <Notice tone={data.settingsIssue === 'denied' ? 'error' : 'warn'} title="Commission is not readable">
          {data.settingsIssue === 'missing-table'
            ? 'The settings table is not on the project yet, so the console cannot know either rate. Money screens show gross only.'
            : data.settingsIssue === 'no-row'
              ? 'The settings table exists but the platform row is missing.'
              : 'The admin read policy on platform_settings is missing, so the rates cannot be read.'}{' '}
          <Link to="/settings" className="font-semibold text-fg underline decoration-white/30 underline-offset-2">
            Open settings
          </Link>
        </Notice>
      ) : null}

      <div className="grid gap-4 lg:grid-cols-[1.4fr_1fr]">
        <div>
          <p className="eyebrow text-[10px]">New sign-ups, last 12 weeks</p>
          {data ? (
            <SignupChart weeks={data.signups} truncated={data.signupsTruncated} />
          ) : (
            <div className="mt-3 h-40 animate-pulse rounded-[20px] bg-white/[0.04]" />
          )}
        </div>

        <div>
          <p className="eyebrow text-[10px]">Commission</p>
          <div className="mt-3 rounded-[20px] border border-hairline bg-surface px-5 py-4">
            {!data ? (
              <div className="space-y-2">
                <Skeleton className="h-4 w-32" />
                <Skeleton className="h-3 w-40" />
              </div>
            ) : data.commission.percentCoachSubscription === null && data.commission.percentClientPayment === null ? (
              <>
                <p className="text-lg font-semibold text-fg-dim">Not configured</p>
                <p className="mt-1 text-[11px] leading-relaxed text-fg-dim">
                  Neither rate is set, so nothing here is split. The numbers are not settled yet; the settings row holds them, and no
                  number is guessed in its place.
                </p>
              </>
            ) : (
              <>
                <dl className="space-y-1.5">
                  <div className="flex items-baseline justify-between gap-3">
                    <dt className="text-[11px] text-fg-dim">Coach subscription</dt>
                    <dd className="text-sm font-semibold text-fg">
                      {data.commission.percentCoachSubscription === null
                        ? 'not set'
                        : `${data.commission.percentCoachSubscription}%`}
                    </dd>
                  </div>
                  <div className="flex items-baseline justify-between gap-3">
                    <dt className="text-[11px] text-fg-dim">Client payment</dt>
                    <dd className="text-sm font-semibold text-fg">
                      {data.commission.percentClientPayment === null ? 'not set' : `${data.commission.percentClientPayment}%`}
                    </dd>
                  </div>
                </dl>
                <p className="mt-2 text-[11px] text-fg-dim">
                  {data.commission.basis === null
                    ? 'No basis set, so neither applies yet.'
                    : data.commission.basis === 'both'
                      ? 'On coach subscriptions and client payments.'
                      : data.commission.basis === 'coach_subscription'
                        ? 'On the coach subscription only.'
                        : 'On the client payment only.'}
                </p>
                {data.revenueThisMonth && revenueCommission?.ok ? (
                  <p className="mt-3 text-[13px] text-fg-secondary">
                    This month: {formatCents(revenueCommission.amountCents, data.revenueThisMonth.currency)} commission on{' '}
                    {formatCents(data.revenueThisMonth.grossCents, data.revenueThisMonth.currency)} of client payments.
                  </p>
                ) : null}
              </>
            )}
            <Link to="/settings" className="mt-3 inline-block text-xs font-semibold text-red hover:text-white">
              Edit the settings
            </Link>
          </div>
        </div>
      </div>
    </div>
  );
}
