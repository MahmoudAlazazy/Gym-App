import { useState } from 'react';
import { keepPreviousData, useQuery } from '@tanstack/react-query';
import { readSettings } from '../../data/settings';
import { earningsByCoach, listPayments, listSubscriptions, revenueByMonth, MONEY_PAGE_SIZE, PAYMENTS_PAGE_SIZE } from '../../data/money';
import { commission, commissionCovers, commissionReason } from '../../domain/commission';
import { RevenueChart } from './RevenueChart';
import { useIdentity } from '../../app/identity';
import CoachMoney from './CoachMoney';
import { formatCents, formatMonth } from '../../domain/money';
import { toCommissionConfig } from '../../domain/settings';
import type { SubscriptionStatus } from '../../lib/database.types';
import { formatDay, formatTimestamp } from '../../lib/format';
import { PAYMENT_STATUS_LABELS, SUBSCRIPTION_STATUS_LABELS } from '../../domain/subscription';
import { Badge } from '../../ui/Badge';
import { EmptyState } from '../../ui/EmptyState';
import { Notice } from '../../ui/Notice';
import { Pagination } from '../../ui/Pagination';
import { ScreenHeader } from '../../ui/ScreenHeader';
import { Select } from '../../ui/Field';
import { Skeleton } from '../../ui/Skeleton';
import { t, tt } from '../../lib/copy';

const PAYMENT_TONE = { paid: 'green', pending: 'gold', failed: 'red', refunded: 'neutral' } as const;
const SUB_TONE = {
  active: 'green',
  pending: 'gold',
  past_due: 'red',
  canceled: 'neutral',
  expired: 'neutral',
  rejected: 'red',
} as const;

/**
 * The money screen: the platform's view for an admin, a coach's own for a coach.
 *
 * The choice is a component boundary rather than an early return, so the admin
 * screen's hooks are always the same hooks in the same order. Returning before
 * them made the hook list depend on who was signed in, which the linter refuses
 * and React cannot guarantee.
 */
export default function MoneyPage() {
  const identity = useIdentity();
  if (identity.role === 'coach') return <CoachMoney />;
  return <AdminMoney />;
}

function AdminMoney() {
  const [paymentsPage, setMoneyPage] = useState(0);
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
        eyebrow={t('المدفوعات')}
        title={t('المدفوعات')}
        subtitle={t('من يدفع، ولمن، وما نصيب المنصة.')}
      />

      {/* One line, not a stack: the revenue block is what the admin came for,
          and two notices above it push it off the first screen. Both facts
          keep their own sentence; they share one strip. */}
      {clientRateMissing || revenue.data?.unavailable ? (
        <div className="flex flex-wrap items-center gap-x-6 gap-y-2 rounded-[14px] border border-gold/30 bg-gold/10 px-4 py-2.5 text-[12px] text-gold/90">
          {clientRateMissing ? (
            <span>
              <span className="font-semibold">{t('العمولة غير مُهيّأة')}</span>
              {' '}{t('الأعمدة المتأثرة تعرض الإجمالي بلا تقسيم، والخلية تقول السبب.')}
            </span>
          ) : null}
          {revenue.data?.unavailable ? (
            <span>
              <span className="font-semibold">{t('الإيراد غير مقروء')}</span>{' '}
              {revenue.data.unavailable === 'view-missing'
                ? t('GET /api/admin/revenue لم يجب، فالشاشة ما بتعرضش شهر ما قراتوش.')
                : t('صلاحية قراءة المدفوعات للأدمن ناقصة.')}
            </span>
          ) : null}
        </div>
      ) : null}

      <section>
        <h2 className="section-heading">{t('الإيراد بالشهر')}</h2>
        <p className="mt-1.5 text-[12.5px] text-fg-secondary">{t('الدفعات المدفوعة فقط، مجمّعة بالشهر والعملة.')}</p>

        {revenue.isPending ? (
          <Skeleton className="mt-3 h-40 w-full rounded-[20px]" />
        ) : revenue.data && revenue.data.rows.length === 0 ? (
          <div className="mt-3">
            <EmptyState
              title={t('لا توجد دفعات مدفوعة مسجّلة')}
              body="payments is written by the Paymob webhook with the service role, and nothing in this repository writes it. An empty table means no payment has been recorded yet, not that nobody paid."
            />
          </div>
        ) : revenue.data ? (
          <>
          <RevenueChart
            rows={revenue.data.rows.map((row) => ({
              month: row.month,
              grossCents: row.grossCents,
              currency: row.currency,
              paymentCount: row.paymentCount,
            }))}
          />
          <div className="table-frame mt-3">
            <table className="data-table">
              <thead>
                <tr>
                  <th className="px-4 py-3 font-semibold text-fg-secondary">{t('الشهر')}</th>
                  <th className="num px-4 py-3 text-end font-semibold text-fg-secondary">{t('المدفوعات')}</th>
                  <th className="num px-4 py-3 text-end font-semibold text-fg-secondary">{t('الإجمالي')}</th>
                  <th className="num px-4 py-3 text-end font-semibold text-fg-secondary">{t('العمولة')}</th>
                  <th className="num px-4 py-3 text-end font-semibold text-fg-secondary">{t('الصافي')}</th>
                </tr>
              </thead>
              <tbody>
                {revenue.data.rows.map((row) => {
                  const split = commission(config, 'client_payment', row.grossCents);
                  return (
                    <tr
                      key={`${row.month}-${row.currency}`}
                      className="border-b border-hairline transition-colors last:border-b-0 hover:bg-white/[0.03]"
                    >
                      <td className="px-4 py-3 text-fg">{formatMonth(row.month)}</td>
                      <td className="num px-4 py-3 text-end text-fg-secondary">{row.paymentCount}</td>
                      <td className="num px-4 py-3 text-end text-fg">{formatCents(row.grossCents, row.currency)}</td>
                      <td className="num px-4 py-3 text-end">
                        {split.ok ? (
                          <span className="text-fg">{formatCents(split.amountCents, row.currency)}</span>
                        ) : (
                          <span className="text-[11px] text-fg-dim">{commissionReason(split.reason, 'client_payment')}</span>
                        )}
                      </td>
                      <td className="num px-4 py-3 text-end">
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
          </>
        ) : null}
      </section>

      <section>
        <h2 className="section-heading">{t('المدفوعات')}</h2>
        <p className="mt-1.5 text-[12.5px] text-fg-secondary">{t('الدفعات مرتبة من الأحدث، ومع كل دفعة الاشتراك الذي تخصه.')}</p>

        {payments.isError ? (
          <div className="mt-3">
            <EmptyState title={t('تعذّرت قراءة المدفوعات')} body={payments.error.message} />
          </div>
        ) : payments.isPending ? (
          <Skeleton className="mt-3 h-40 w-full rounded-[20px]" />
        ) : payments.data.rows.length === 0 ? (
          <div className="mt-3">
            <EmptyState
              title={t('لا يوجد صفوف مدفوعات')}
              body="Nothing has been written to payments. This can mean the Paymob webhook is not deployed, no payment has completed, or the admin read policy is missing. The console cannot tell these apart, so it will not claim zero."
            />
          </div>
        ) : (
          <>
            <div className="table-frame mt-3">
              <table className="data-table">
                <thead>
                  <tr>
                    <th className="px-4 py-3 font-semibold text-fg-secondary">{t('التاريخ')}</th>
                    <th className="px-4 py-3 font-semibold text-fg-secondary">{t('العميل')}</th>
                    <th className="px-4 py-3 font-semibold text-fg-secondary">{t('المدرب')}</th>
                    <th className="px-4 py-3 font-semibold text-fg-secondary">{t('الحالة')}</th>
                    <th className="num px-4 py-3 text-end font-semibold text-fg-secondary">{t('القيمة')}</th>
                  </tr>
                </thead>
                <tbody>
                  {payments.data.rows.map((payment) => (
                    <tr key={payment.id} className="border-b border-hairline last:border-b-0">
                      <td className="px-4 py-3 text-[11px] text-fg-dim">{formatTimestamp(payment.createdAt)}</td>
                      <td className="px-4 py-3 text-fg">{payment.clientName ?? <span className="text-fg-dim">—</span>}</td>
                      <td className="px-4 py-3 text-fg-secondary">
                        {payment.coachName ?? <span className="text-fg-dim">—</span>}
                      </td>
                      <td className="px-4 py-3">
                        <Badge tone={PAYMENT_TONE[payment.status]}>{PAYMENT_STATUS_LABELS[payment.status] ?? '—'}</Badge>
                      </td>
                      <td className="num px-4 py-3 text-end text-fg">
                        {payment.amountCents === null ? (
                          <span className="text-fg-dim">{t('بدون مبلغ')}</span>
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
              pageSize={PAYMENTS_PAGE_SIZE}
              total={payments.data.total}
              onPage={setMoneyPage}
              kind="payment"
            />
          </>
        )}
      </section>

      <section>
        <h2 className="section-heading">{t('لكل مدرب')}</h2>
        <p className="mt-1.5 text-[12.5px] text-fg-secondary">{t('الإجمالي المسجّل لكل مدرب، وما يتبقى بعد نصيب المنصة.')}</p>

        {earnings.data?.unavailable ? (
          <div className="mt-3">
            <Notice tone="warn" title={t('عرض الإيرادات ناقص')}>
              {' '}{t('شغّل')}{' '}<code className="rounded bg-white/5 px-1.5 py-0.5">/api/admin/coach-earnings</code> {' '}{t('حتى ذلك الحين يُترك هذا الجدول خارج الشاشة بدلًا من عرضه فارغًا.')}{' '}</Notice>
          </div>
        ) : earnings.isPending ? (
          <Skeleton className="mt-3 h-32 w-full rounded-[20px]" />
        ) : earnings.data && earnings.data.rows.length === 0 ? (
          <div className="mt-3">
            <EmptyState title={t('لا يوجد مدرب له مدفوعات بعد')} body={t('هذا مبني على الدفعات المدفوعة المرتبطة باشتراك. لا توجد أي واحدة، فلا شيء يتقسم.')} />
          </div>
        ) : earnings.data ? (
          <div className="table-frame mt-3">
            <table className="data-table">
              <thead>
                <tr>
                  <th className="px-4 py-3 font-semibold text-fg-secondary">{t('المدرب')}</th>
                  <th className="num px-4 py-3 text-end font-semibold text-fg-secondary">{t('المدفوعات')}</th>
                  <th className="num px-4 py-3 text-end font-semibold text-fg-secondary">{t('الإجمالي')}</th>
                  <th className="num px-4 py-3 text-end font-semibold text-fg-secondary">
                    {onCoachMoney ? t('نصيب المنصة') : t('العمولة')}
                  </th>
                  <th className="num px-4 py-3 text-end font-semibold text-fg-secondary">{t('الباقي للمدرب')}</th>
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
                          {row.lastPaymentAt ? tt`آخر دفعة ${formatDay(row.lastPaymentAt.slice(0, 10))}` : t('لا توجد دفعة بعد')}
                        </p>
                      </td>
                      <td className="num px-4 py-3 text-end text-fg-secondary">{row.paymentCount}</td>
                      <td className="num px-4 py-3 text-end text-fg">{formatCents(row.grossCents, row.currency)}</td>
                      <td className="num px-4 py-3 text-end">
                        {split.ok ? (
                          <span className="text-fg">{formatCents(split.amountCents, row.currency)}</span>
                        ) : (
                          <span className="text-[11px] text-fg-dim">{commissionReason(split.reason, 'coach_subscription')}</span>
                        )}
                      </td>
                      <td className="num px-4 py-3 text-end">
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
            <h2 className="section-heading">{t('الاشتراكات')}</h2>
            <p className="mt-1.5 text-[12.5px] text-fg-secondary">
              {' '}{t('الاشتراك الذي يحمله كل عميل. السعر المعروض هو سعر الخطة الحالي، وليس ما دفعه العميل.')}{' '}</p>
          </div>
          <div className="w-44">
            <Select
              aria-label={t('حالة الاشتراك')}
              value={subStatus}
              onChange={(event) => {
                setSubStatus(event.target.value as '' | SubscriptionStatus);
                setSubsPage(0);
              }}
            >
              <option value="">{t('كل الحالات')}</option>
              <option value="active">{t('نشط')}</option>
              <option value="pending">{t('تحت المراجعة')}</option>
              <option value="past_due">{t('متأخر')}</option>
              <option value="canceled">{t('ملغي')}</option>
              <option value="expired">{t('منتهي')}</option>
            </Select>
          </div>
        </div>

        {subscriptions.isError ? (
          <div className="mt-3">
            <EmptyState title={t('تعذّرت قراءة الاشتراكات')} body={subscriptions.error.message} />
          </div>
        ) : subscriptions.isPending ? (
          <Skeleton className="mt-3 h-40 w-full rounded-[20px]" />
        ) : subscriptions.data.rows.length === 0 ? (
          <div className="mt-3">
            <EmptyState
              title={t('لا يوجد اشتراك في الفلتر ده')}
              body={t('إذا كنت تعرف أن هناك عملاء يدفعون، فالقائمة الفارغة هنا معناها صلاحية ناقصة، لا منصة فارغة. صفحة الرئيسية تقارن هذا بعدد عملاء المدربين.')}
            />
          </div>
        ) : (
          <>
            <div className="table-frame mt-3">
              <table className="data-table">
                <thead>
                  <tr>
                    <th className="px-4 py-3 font-semibold text-fg-secondary">{t('العميل')}</th>
                    <th className="px-4 py-3 font-semibold text-fg-secondary">{t('المدرب')}</th>
                    <th className="px-4 py-3 font-semibold text-fg-secondary">{t('الخطة')}</th>
                    <th className="px-4 py-3 font-semibold text-fg-secondary">{t('الحالة')}</th>
                    <th className="num px-4 py-3 text-end font-semibold text-fg-secondary">{t('الفترة تنتهي')}</th>
                  </tr>
                </thead>
                <tbody>
                  {subscriptions.data.rows.map((subscription) => (
                    <tr key={subscription.id} className="border-b border-hairline last:border-b-0">
                      <td className="px-4 py-3 text-fg">{subscription.clientName ?? <span className="text-fg-dim">—</span>}</td>
                      <td className="px-4 py-3 text-fg-secondary">{subscription.coachName ?? <span className="text-fg-dim">—</span>}</td>
                      <td className="px-4 py-3 text-fg-secondary">
                        {subscription.planName ?? '—'}
                        <p className="text-[11px] text-fg-dim">{formatCents(subscription.priceCents, subscription.currency)} {' '}{t('سعر الخطة')}</p>
                      </td>
                      <td className="px-4 py-3">
                        <Badge tone={SUB_TONE[subscription.status]}>{SUBSCRIPTION_STATUS_LABELS[subscription.status]}</Badge>
                      </td>
                      <td className="num px-4 py-3 text-end text-[11px] text-fg-dim">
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
              kind="subscription"
            />
          </>
        )}
      </section>

      {!onClientMoney && !clientRateMissing ? (
        <Notice>
          {' '}{t('أساس العمولة مضبوط على')}{' '}{config.basis === 'coach_subscription' ? 'the coach subscription' : config.basis}{t('، فصفوف مدفوعات العملاء أعلاه تعرض الإجمالي بلا تقسيم. هذه هي القاعدة المضبوطة، لا بيانات ناقصة.')}{' '}</Notice>
      ) : null}
    </div>
  );
}
