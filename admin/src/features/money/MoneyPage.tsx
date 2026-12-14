import { useState } from 'react';
import { keepPreviousData, useQuery } from '@tanstack/react-query';
import { readSettings } from '../../data/settings';
import { earningsByCoach, listPayments, listSubscriptions, revenueByMonth, MONEY_PAGE_SIZE } from '../../data/money';
import { commission, commissionCovers, commissionReason } from '../../domain/commission';
import { formatCents, formatMonth } from '../../domain/money';
import { toCommissionConfig } from '../../domain/settings';
import type { SubscriptionStatus } from '../../lib/database.types';
import { formatDay, formatTimestamp } from '../../lib/format';
import { Badge } from '../../ui/Badge';
import { EmptyState } from '../../ui/EmptyState';
import { Notice } from '../../ui/Notice';
import { Pagination } from '../../ui/Pagination';
import { ScreenHeader } from '../../ui/ScreenHeader';
import { Select } from '../../ui/Field';
import { Skeleton } from '../../ui/Skeleton';

const PAYMENT_TONE = { paid: 'green', pending: 'gold', failed: 'red', refunded: 'neutral' } as const;
const SUB_TONE = {
  active: 'green',
  pending: 'gold',
  past_due: 'red',
  canceled: 'neutral',
  expired: 'neutral',
  rejected: 'red',
} as const;

export default function MoneyPage() {
  const [paymentsPage, setPaymentsPage] = useState(0);
  const [subsPage, setSubsPage] = useState(0);
  const [subStatus, setSubStatus] = useState<'' | SubscriptionStatus>('active');

  const settings = useQuery({ queryKey: ['settings'], queryFn: readSettings });
  const revenue = useQuery({ queryKey: ['revenue'], queryFn: revenueByMonth });
  const earnings = useQuery({ queryKey: ['earnings'], queryFn: earningsByCoach });
  const payments = useQuery({
    queryKey: ['payments', paymentsPage],
    queryFn: () => listPayments(paymentsPage),
    placeholderData: keepPreviousData,
  });
  const subscriptions = useQuery({
    queryKey: ['subscriptions', subsPage, subStatus],
    queryFn: () => listSubscriptions({ page: subsPage, status: subStatus === '' ? null : subStatus }),
    placeholderData: keepPreviousData,
  });

  const config = toCommissionConfig(settings.data?.status === 'ok' ? settings.data.settings : null);
  const onClientMoney = commissionCovers(config, 'client_payment');
  const onCoachMoney = commissionCovers(config, 'coach_subscription');
  const clientRateMissing = config.percentClientPayment === null;

  return (
    <div className="space-y-8">
      <ScreenHeader
        eyebrow="Money"
        title="Money"
        subtitle="What was paid, to whom, and the platform's cut. Every figure here comes from payments, the only table with a real transaction amount."
      />

      {clientRateMissing ? (
        <Notice title="Commission is not configured">
          At least one rate is empty in settings, so the affected columns show gross with no split. Gross amounts are real; the commission
          and net columns say which rate is missing.
        </Notice>
      ) : null}

      {revenue.data?.unavailable ? (
        <Notice tone={revenue.data.unavailable === 'blocked' ? 'error' : 'warn'} title="Revenue is not readable">
          {revenue.data.unavailable === 'view-missing'
            ? 'The platform_revenue_monthly view is not on the project, and PostgREST here refuses aggregate functions, so the console cannot sum payments itself. Run supabase/19-admin-console.sql.'
            : 'The admin read policy on payments is missing, so the view returns nothing for this account.'}
        </Notice>
      ) : null}

      <section>
        <h2 className="text-lg font-semibold text-fg">Revenue by month</h2>
        <p className="mt-1 text-[13px] text-fg-secondary">Paid payments only, grouped in SQL by month and currency.</p>

        {revenue.isPending ? (
          <Skeleton className="mt-3 h-40 w-full rounded-[20px]" />
        ) : revenue.data && revenue.data.rows.length === 0 ? (
          <div className="mt-3">
            <EmptyState
              title="No paid payments recorded"
              body="payments is written by the Paymob webhook with the service role, and nothing in this repository writes it. An empty table means no payment has been recorded yet, not that nobody paid."
            />
          </div>
        ) : revenue.data ? (
          <div className="mt-3 overflow-hidden rounded-[20px] border border-hairline">
            <table className="w-full border-collapse text-left text-[13px]">
              <thead>
                <tr className="border-b border-hairline bg-white/[0.02]">
                  <th className="px-4 py-3 font-semibold text-fg-secondary">Month</th>
                  <th className="px-4 py-3 text-right font-semibold text-fg-secondary">Payments</th>
                  <th className="px-4 py-3 text-right font-semibold text-fg-secondary">Gross</th>
                  <th className="px-4 py-3 text-right font-semibold text-fg-secondary">Commission</th>
                  <th className="px-4 py-3 text-right font-semibold text-fg-secondary">Net</th>
                </tr>
              </thead>
              <tbody>
                {revenue.data.rows.map((row) => {
                  const split = commission(config, 'client_payment', row.grossCents);
                  return (
                    <tr key={`${row.month}-${row.currency}`} className="border-b border-hairline last:border-b-0">
                      <td className="px-4 py-3 text-fg">{formatMonth(row.month)}</td>
                      <td className="px-4 py-3 text-right text-fg-secondary">{row.paymentCount}</td>
                      <td className="px-4 py-3 text-right text-fg">{formatCents(row.grossCents, row.currency)}</td>
                      <td className="px-4 py-3 text-right">
                        {split.ok ? (
                          <span className="text-fg">{formatCents(split.amountCents, row.currency)}</span>
                        ) : (
                          <span className="text-[11px] text-fg-dim">{commissionReason(split.reason, 'client_payment')}</span>
                        )}
                      </td>
                      <td className="px-4 py-3 text-right">
                        {split.ok ? (
                          <span className="text-fg">{formatCents(split.netCents, row.currency)}</span>
                        ) : (
                          <span className="text-fg-dim">—</span>
                        )}
                      </td>
                    </tr>
                  );
                })}
              </tbody>
            </table>
          </div>
        ) : null}
      </section>

      <section>
        <h2 className="text-lg font-semibold text-fg">Payments</h2>
        <p className="mt-1 text-[13px] text-fg-secondary">Newest first, with the subscription each one settles.</p>

        {payments.isError ? (
          <div className="mt-3">
            <EmptyState title="Could not read payments" body={payments.error.message} />
          </div>
        ) : payments.isPending ? (
          <Skeleton className="mt-3 h-40 w-full rounded-[20px]" />
        ) : payments.data.rows.length === 0 ? (
          <div className="mt-3">
            <EmptyState
              title="No payment rows"
              body="Nothing has been written to payments. This can mean the Paymob webhook is not deployed, no payment has completed, or the admin read policy is missing. The console cannot tell these apart, so it will not claim zero."
            />
          </div>
        ) : (
          <>
            <div className="mt-3 overflow-hidden rounded-[20px] border border-hairline">
              <table className="w-full border-collapse text-left text-[13px]">
                <thead>
                  <tr className="border-b border-hairline bg-white/[0.02]">
                    <th className="px-4 py-3 font-semibold text-fg-secondary">When</th>
                    <th className="px-4 py-3 font-semibold text-fg-secondary">Client</th>
                    <th className="px-4 py-3 font-semibold text-fg-secondary">Coach</th>
                    <th className="px-4 py-3 font-semibold text-fg-secondary">Status</th>
                    <th className="px-4 py-3 text-right font-semibold text-fg-secondary">Amount</th>
                  </tr>
                </thead>
                <tbody>
                  {payments.data.rows.map((payment) => (
                    <tr key={payment.id} className="border-b border-hairline last:border-b-0">
                      <td className="px-4 py-3 text-[11px] text-fg-dim">{formatTimestamp(payment.createdAt)}</td>
                      <td className="px-4 py-3 text-fg">{payment.clientName ?? <span className="text-fg-dim">unknown</span>}</td>
                      <td className="px-4 py-3 text-fg-secondary">
                        {payment.coachName ?? <span className="text-fg-dim">unknown</span>}
                        {payment.planName ? <p className="text-[11px] text-fg-dim">{payment.planName}</p> : null}
                      </td>
                      <td className="px-4 py-3">
                        <Badge tone={PAYMENT_TONE[payment.status]}>{payment.status}</Badge>
                      </td>
                      <td className="px-4 py-3 text-right text-fg">
                        {payment.amountCents === null ? (
                          <span className="text-fg-dim">no amount</span>
                        ) : (
                          formatCents(payment.amountCents, payment.currency)
                        )}
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
            <Pagination
              page={paymentsPage}
              pageSize={MONEY_PAGE_SIZE}
              total={payments.data.total}
              onPage={setPaymentsPage}
              noun={payments.data.total === 1 ? 'payment' : 'payments'}
            />
          </>
        )}
      </section>

      <section>
        <h2 className="text-lg font-semibold text-fg">Per coach</h2>
        <p className="mt-1 text-[13px] text-fg-secondary">Gross recorded against each coach, and what is left after the platform's cut.</p>

        {earnings.data?.unavailable ? (
          <div className="mt-3">
            <Notice tone="warn" title="The earnings view is missing">
              Run <code className="rounded bg-white/5 px-1.5 py-0.5">supabase/19-admin-console.sql</code> to add coach_earnings. Until then
              this table cannot be built, and it is left out rather than shown empty.
            </Notice>
          </div>
        ) : earnings.isPending ? (
          <Skeleton className="mt-3 h-32 w-full rounded-[20px]" />
        ) : earnings.data && earnings.data.rows.length === 0 ? (
          <div className="mt-3">
            <EmptyState title="No coach has been paid yet" body="This is built from paid payments linked to a subscription. With none recorded, there is nothing to split." />
          </div>
        ) : earnings.data ? (
          <div className="mt-3 overflow-hidden rounded-[20px] border border-hairline">
            <table className="w-full border-collapse text-left text-[13px]">
              <thead>
                <tr className="border-b border-hairline bg-white/[0.02]">
                  <th className="px-4 py-3 font-semibold text-fg-secondary">Coach</th>
                  <th className="px-4 py-3 text-right font-semibold text-fg-secondary">Payments</th>
                  <th className="px-4 py-3 text-right font-semibold text-fg-secondary">Gross</th>
                  <th className="px-4 py-3 text-right font-semibold text-fg-secondary">
                    {onCoachMoney ? 'Platform cut' : 'Commission'}
                  </th>
                  <th className="px-4 py-3 text-right font-semibold text-fg-secondary">Coach keeps</th>
                </tr>
              </thead>
              <tbody>
                {earnings.data.rows.map((row) => {
                  const split = commission(config, 'coach_subscription', row.grossCents);
                  return (
                    <tr key={`${row.coachId}-${row.currency}`} className="border-b border-hairline last:border-b-0">
                      <td className="px-4 py-3">
                        <p className="text-fg">{row.name}</p>
                        <p className="text-[11px] text-fg-dim">
                          last payment {row.lastPaymentAt ? formatDay(row.lastPaymentAt.slice(0, 10)) : 'never'}
                        </p>
                      </td>
                      <td className="px-4 py-3 text-right text-fg-secondary">{row.paymentCount}</td>
                      <td className="px-4 py-3 text-right text-fg">{formatCents(row.grossCents, row.currency)}</td>
                      <td className="px-4 py-3 text-right">
                        {split.ok ? (
                          <span className="text-fg">{formatCents(split.amountCents, row.currency)}</span>
                        ) : (
                          <span className="text-[11px] text-fg-dim">{commissionReason(split.reason, 'coach_subscription')}</span>
                        )}
                      </td>
                      <td className="px-4 py-3 text-right">
                        {split.ok ? <span className="text-fg">{formatCents(split.netCents, row.currency)}</span> : <span className="text-fg-dim">—</span>}
                      </td>
                    </tr>
                  );
                })}
              </tbody>
            </table>
          </div>
        ) : null}
      </section>

      <section>
        <div className="flex flex-wrap items-end justify-between gap-3">
          <div>
            <h2 className="text-lg font-semibold text-fg">Subscriptions</h2>
            <p className="mt-1 text-[13px] text-fg-secondary">
              The membership each client holds. The price shown is the plan's current price, not what he was charged.
            </p>
          </div>
          <div className="w-44">
            <Select
              aria-label="Subscription status"
              value={subStatus}
              onChange={(event) => {
                setSubStatus(event.target.value as '' | SubscriptionStatus);
                setSubsPage(0);
              }}
            >
              <option value="">All statuses</option>
              <option value="active">Active</option>
              <option value="pending">Pending</option>
              <option value="past_due">Past due</option>
              <option value="canceled">Canceled</option>
              <option value="expired">Expired</option>
            </Select>
          </div>
        </div>

        {subscriptions.isError ? (
          <div className="mt-3">
            <EmptyState title="Could not read subscriptions" body={subscriptions.error.message} />
          </div>
        ) : subscriptions.isPending ? (
          <Skeleton className="mt-3 h-40 w-full rounded-[20px]" />
        ) : subscriptions.data.rows.length === 0 ? (
          <div className="mt-3">
            <EmptyState
              title="No subscription in this filter"
              body="If you know clients are paying, an empty list here is the missing admin read policy, not an empty platform. The overview page checks that against the coach client counts."
            />
          </div>
        ) : (
          <>
            <div className="mt-3 overflow-hidden rounded-[20px] border border-hairline">
              <table className="w-full border-collapse text-left text-[13px]">
                <thead>
                  <tr className="border-b border-hairline bg-white/[0.02]">
                    <th className="px-4 py-3 font-semibold text-fg-secondary">Client</th>
                    <th className="px-4 py-3 font-semibold text-fg-secondary">Coach</th>
                    <th className="px-4 py-3 font-semibold text-fg-secondary">Plan</th>
                    <th className="px-4 py-3 font-semibold text-fg-secondary">Status</th>
                    <th className="px-4 py-3 text-right font-semibold text-fg-secondary">Period ends</th>
                  </tr>
                </thead>
                <tbody>
                  {subscriptions.data.rows.map((subscription) => (
                    <tr key={subscription.id} className="border-b border-hairline last:border-b-0">
                      <td className="px-4 py-3 text-fg">{subscription.clientName ?? <span className="text-fg-dim">unknown</span>}</td>
                      <td className="px-4 py-3 text-fg-secondary">{subscription.coachName ?? <span className="text-fg-dim">unknown</span>}</td>
                      <td className="px-4 py-3 text-fg-secondary">
                        {subscription.planName ?? 'unknown'}
                        <p className="text-[11px] text-fg-dim">{formatCents(subscription.priceCents, subscription.currency)} list</p>
                      </td>
                      <td className="px-4 py-3">
                        <Badge tone={SUB_TONE[subscription.status]}>{subscription.status.replace('_', ' ')}</Badge>
                      </td>
                      <td className="px-4 py-3 text-right text-[11px] text-fg-dim">
                        {subscription.currentPeriodEnd ? formatDay(subscription.currentPeriodEnd.slice(0, 10)) : '—'}
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
            <Pagination
              page={subsPage}
              pageSize={MONEY_PAGE_SIZE}
              total={subscriptions.data.total}
              onPage={setSubsPage}
              noun={subscriptions.data.total === 1 ? 'subscription' : 'subscriptions'}
            />
          </>
        )}
      </section>

      {!onClientMoney && !clientRateMissing ? (
        <Notice>
          The commission basis is set to {config.basis === 'coach_subscription' ? 'the coach subscription' : config.basis}, so the client
          payment rows above show gross with no split. That is the configured rule, not missing data.
        </Notice>
      ) : null}
    </div>
  );
}
