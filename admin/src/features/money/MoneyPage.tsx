import { useState } from 'react';
import { Link } from 'react-router-dom';
import { keepPreviousData, useQuery } from '@tanstack/react-query';
import { readSettings } from '../../data/settings';
import { earningsByCoach, listPayments, revenueByMonth, PAYMENTS_PAGE_SIZE } from '../../data/money';
import { commissionCovers } from '../../domain/commission';
import { RevenueChart } from './RevenueChart';
import { useIdentity } from '../../app/identity';
import CoachMoney from './CoachMoney';
import { ManualPayment } from './ManualPayment';
import { formatCents, formatMonth } from '../../domain/money';
import { toCommissionConfig } from '../../domain/settings';
import { formatDay, formatTimestamp } from '../../lib/format';
import { PAYMENT_STATUS_LABELS } from '../../domain/subscription';
import { Badge } from '../../ui/Badge';
import { EmptyState } from '../../ui/EmptyState';
import { Notice } from '../../ui/Notice';
import { Pagination } from '../../ui/Pagination';
import { ScreenHeader } from '../../ui/ScreenHeader';
import { Skeleton } from '../../ui/Skeleton';
import { t, tt } from '../../lib/copy';

const PAYMENT_TONE = { paid: 'green', pending: 'gold', failed: 'red', refunded: 'neutral' } as const;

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

  const settings = useQuery({ queryKey: ['settings'], queryFn: readSettings });
  const revenue = useQuery({ queryKey: ['revenue'], queryFn: revenueByMonth });
  const earnings = useQuery({ queryKey: ['earnings'], queryFn: earningsByCoach });
  const payments = useQuery({
    queryKey: ['payments', paymentsPage],
    queryFn: () => listPayments(paymentsPage),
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
                  return (
                    <tr
                      key={`${row.month}-${row.currency}`}
                      className="border-b border-hairline transition-colors last:border-b-0 hover:bg-white/[0.03]"
                    >
                      <td className="px-4 py-3 text-fg">{formatMonth(row.month)}</td>
                      <td className="num px-4 py-3 text-end text-fg-secondary">{row.paymentCount}</td>
                      <td className="num px-4 py-3 text-end text-fg">{formatCents(row.grossCents, row.currency)}</td>
                      <td className="num px-4 py-3 text-end">
                        <span className="text-fg">{formatCents(row.platformCents, row.currency)}</span>
                      </td>
                      <td className="num px-4 py-3 text-end">
                        <span className="text-fg">{formatCents(row.coachCents, row.currency)}</span>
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
        <ManualPayment clientPaymentPercent={config.percentClientPayment} />
      </section>

      {/* What used to sit beside the record-a-payment card now lives where it
          belongs: the client's own plan on the plans page, the numbers money is
          sent to in settings. The payments screen is money only. */}
      <div className="space-y-1 text-[12px] text-fg-dim">
        <p>
          {t('أسعار اشتراك العميل من غير مدرب بقت في صفحة الخطط والعضويات:')}{' '}
          <Link to="/plans" className="font-semibold text-red hover:underline">
            {t('خطط العملاء')}
          </Link>
        </p>
        <p>
          {t('أرقام الدفع اللي العميل والمدرب بيحوّلوا عليها بقت في الإعدادات:')}{' '}
          <Link to="/settings" className="font-semibold text-red hover:underline">
            {t('أرقام الدفع')}
          </Link>
        </p>
      </div>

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
                        <span className="text-fg">{formatCents(row.commissionCents, row.currency)}</span>
                      </td>
                      <td className="num px-4 py-3 text-end">
                        <span className="text-fg">{formatCents(row.netCents, row.currency)}</span>
                      </td>
                    </tr>
                  );
                })}
              </tbody>
            </table>
          </div>
        ) : null}
      </section>

      {/* The subscriptions used to live here, in a fourth table under the
          payments. They are their own screen now: this page is money only. */}
      <p className="text-[12px] text-fg-dim">
        {t('الاشتراكات مش هنا. كل اشتراك — مع مدرب، أو على خطة المنصة، أو تجربة — ليه صفحته:')}{' '}
        <Link to="/subscriptions" className="font-semibold text-red hover:underline">
          {t('صفحة الاشتراكات')}
        </Link>
      </p>

      {!onClientMoney && !clientRateMissing ? (
        <Notice>
          {' '}{t('أساس العمولة مضبوط على')}{' '}{config.basis === 'coach_subscription' ? 'the coach subscription' : config.basis}{t('، فصفوف مدفوعات العملاء أعلاه تعرض الإجمالي بلا تقسيم. هذه هي القاعدة المضبوطة، لا بيانات ناقصة.')}{' '}</Notice>
      ) : null}
    </div>
  );
}
