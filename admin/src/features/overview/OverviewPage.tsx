import { useIdentity } from '../../app/identity';
import CoachOverview from './CoachOverview';
import { useQuery } from '@tanstack/react-query';
import { Link } from 'react-router-dom';
import { loadOverview, type CountRead } from '../../data/overview';
import type { CoachEarningRow, PaymentRow } from '../../data/money';
import type { PaymentStatus } from '../../lib/database.types';
import { formatCents } from '../../domain/money';
import { commission } from '../../domain/commission';
import { formatDay } from '../../lib/format';
import { counted } from '../../lib/arabic';
import { PAYMENT_STATUS_LABELS } from '../../domain/subscription';
import { Badge } from '../../ui/Badge';
import { Card, CardHeader } from '../../ui/Card';
import { CountUp } from '../../ui/CountUp';
import { EmptyState } from '../../ui/EmptyState';
import { Notice } from '../../ui/Notice';
import { ScreenHeader } from '../../ui/ScreenHeader';
import { StatCard, StatCardSkeleton } from '../../ui/StatCard';
import { Button } from '../../ui/Button';
import { Skeleton } from '../../ui/Skeleton';
import { SignupChart } from './SignupChart';
import { t, tt } from '../../lib/copy';

const PAYMENT_TONE: Record<PaymentStatus, 'green' | 'gold' | 'red' | 'neutral'> = {
  paid: 'green',
  refunded: 'gold',
  failed: 'red',
  pending: 'neutral',
};

function statusWord(status: string): string {
  return PAYMENT_STATUS_LABELS[status] ?? '—';
}

const LINK_CLASS = 'text-[11px] font-semibold text-red hover:text-white';

export default function OverviewPage() {
  // One console, two scopes: a coach's overview is his own numbers, and every
  // read behind it is scoped by the policies rather than by a role check here.
  const identity = useIdentity();
  if (identity.role === 'coach') return <CoachOverview />;

  const overview = useQuery({ queryKey: ['overview'], queryFn: loadOverview });

  if (overview.isError) {
    return (
      <EmptyState
        title={t('تعذّرت قراءة المنصة')}
        body={overview.error.message}
        action={
          <Button variant="secondary" onClick={() => void overview.refetch()}>
            {' '}{t('أعد المحاولة')}{' '}</Button>
        }
      />
    );
  }

  const data = overview.data;
  const revenueCommission =
    data?.revenueThisMonth ? commission(data.commission, 'client_payment', data.revenueThisMonth.grossCents) : null;
  const signupTotal = data ? data.signups.reduce((sum, week) => sum + week.count, 0) : 0;

  return (
    <div className="space-y-6">
      <ScreenHeader
        eyebrow={t('الرئيسية')}
        title={t('المنصة')}
        subtitle={t('ملخص أداء المنصة خلال الفترة الحالية.')}
      />

      <div className="stagger grid gap-3 sm:grid-cols-2 xl:grid-cols-4">
        {!data ? (
          Array.from({ length: 4 }, (_, index) => <StatCardSkeleton key={index} />)
        ) : (
          <>
            <StatCard label={t('المدربون')} value={data.coaches} hint={tt`${counted(data.clientsCountedByCoaches, 'client')} موزعون عليهم`} />
            <StatCard label={t('العملاء')} value={data.clients} hint={tt`${counted(data.clients, 'account')} على المنصة`} />
            <StatCard
              label={t('اشتراكات نشطة')}
              value={data.subscriptionsLookBlocked ? t('محجوب') : data.activeSubscriptions}
              tone={data.subscriptionsLookBlocked ? 'muted' : 'default'}
              hint={
                data.subscriptionsLookBlocked
                  ? t('المدربون يعدّون عملاء، ولا صف اشتراك واحد مقروء')
                  : t('قيد التشغيل')
              }
            />
            <StatCard
              label={t('إيراد هذا الشهر')}
              value={
                data.revenueUnavailable
                  ? t('غير متاح')
                  : data.revenueThisMonth
                    ? data.revenueThisMonth.grossCents
                    : '—'
              }
              format={
                data.revenueThisMonth
                  ? (cents) => formatCents(cents, data.revenueThisMonth!.currency)
                  : undefined
              }
              tone={data.revenueUnavailable ? 'muted' : 'default'}
              hint={
                data.revenueUnavailable === 'view-missing'
                  ? t('عرض الإيرادات ليس على المشروع بعد')
                  : data.revenueUnavailable === 'blocked'
                    ? t('صلاحية قراءة المدفوعات للأدمن ناقصة')
                    : data.revenueThisMonth
                      ? tt`${counted(data.revenueThisMonth.paymentCount, 'payment')} مدفوعة`
                      : undefined
              }
            />
          </>
        )}
      </div>

      {data?.subscriptionsLookBlocked ? (
        <Notice tone="warn" title={t('الاشتراكات تبدو محجوبة لا فارغة')}>
          {' '}{t('المدربون يعدّون')}{' '}{counted(data.clientsCountedByCoaches, 'client')} {' '}{t('بينهم، ومشغّل قاعدة البيانات يبقي هذا العدد متوافقًا مع الاشتراكات النشطة، لكن حساب الأدمن هذا يقرأ')}{' '}{counted(data.activeSubscriptions, 'subscription')} {' '}{t('فقط. هذه بصمة سياسة أدمن ناقصة، لا منصة بلا مشتركين. شغّل')}{' '}<code className="rounded bg-white/5 px-1.5 py-0.5">supabase/19-admin-console.sql</code>.
        </Notice>
      ) : null}

      {data?.settingsIssue ? (
        <Notice tone={data.settingsIssue === 'denied' ? 'error' : 'warn'} title={t('العمولة غير مقروءة')}>
          {data.settingsIssue === 'missing-table'
            ? t('جدول الإعدادات ليس على المشروع بعد، فالكونسول لا يعرف أي نسبة. شاشات المدفوعات تعرض الإجمالي فقط.')
            : data.settingsIssue === 'no-row'
              ? t('جدول الإعدادات موجود فقط صف المنصة ناقص.')
              : t('صلاحية قراءة إعدادات المنصة للأدمن ناقصة، فالنسب غير مقروءة.')}{' '}
          <Link to="/settings" className="font-semibold text-fg underline decoration-white/30 underline-offset-2">
            {' '}{t('افتح الإعدادات')}{' '}</Link>
        </Notice>
      ) : null}

      <div className="reveal grid gap-4 lg:grid-cols-[1.4fr_1fr]">
        <Card>
          <div className="px-5 pt-5">
            <span className="label text-fg-secondary">{t('تسجيلات جديدة، آخر 12 أسبوع')}</span>
            {data ? (
              <p className="num mt-1.5 text-[11px] text-fg-dim">
                {counted(signupTotal, 'account', { get one() { return t('جديد'); }, get two() { return t('جديدان'); }, get few() { return t('جديدة'); }, get many() { return t('جديدًا'); }, get en() { return 'new'; } })}
              </p>
            ) : null}
          </div>
          <div className="px-5 pb-5">
            {data ? (
              <SignupChart weeks={data.signups} truncated={data.signupsTruncated} />
            ) : (
              <div className="mt-4 h-40 animate-pulse rounded-xl bg-white/[0.04]" />
            )}
          </div>
        </Card>

        <Card>
          <CardHeader label={t('العمولة')} action={<Link to="/settings" className={LINK_CLASS}>{t('تعديل')}</Link>} />
          <div className="px-5 pb-5">
            {!data ? (
              <div className="mt-4 space-y-2">
                <Skeleton className="h-4 w-32" />
                <Skeleton className="h-3 w-40" />
              </div>
            ) : data.commission.percentCoachSubscription === null && data.commission.percentClientPayment === null ? (
              <>
                <p className="mt-3 text-lg font-semibold text-fg-dim">{t('غير مُهيّأ')}</p>
                <p className="mt-1 text-[11px] leading-relaxed text-fg-dim">
                  {' '}{t('لا نسبة محددة، فلا شيء يُقسَم هنا. الأرقام لم تُثبَّت بعد: صف الإعدادات هو مكانها، ولا يُخترع رقم بدلًا منها.')}{' '}</p>
              </>
            ) : (
              <>
                <dl className="mt-3 space-y-1.5">
                  <div className="flex items-baseline justify-between gap-3">
                    <dt className="text-[11px] text-fg-dim">{t('اشتراك المدرب')}</dt>
                    <dd className="text-sm font-semibold text-fg">
                      {data.commission.percentCoachSubscription === null
                        ? 'not set'
                        : `${data.commission.percentCoachSubscription}%`}
                    </dd>
                  </div>
                  <div className="flex items-baseline justify-between gap-3">
                    <dt className="text-[11px] text-fg-dim">{t('دفع العميل')}</dt>
                    <dd className="text-sm font-semibold text-fg">
                      {data.commission.percentClientPayment === null ? 'not set' : `${data.commission.percentClientPayment}%`}
                    </dd>
                  </div>
                </dl>
                <p className="mt-2 text-[11px] text-fg-dim">
                  {data.commission.basis === null
                    ? t('لا يوجد أساس محدد، فلا تُطبَّق عمولة.')
                    : data.commission.basis === 'both'
                      ? t('على اشتراكات المدربين ومدفوعات العملاء.')
                      : data.commission.basis === 'coach_subscription'
                        ? t('على اشتراك المدرب فقط.')
                        : t('على دفع العميل فقط.')}
                </p>
                {data.revenueThisMonth && revenueCommission?.ok ? (
                  <p className="mt-3 text-[13px] text-fg-secondary">
                    {' '}{t('هذا الشهر:')}{' '}{formatCents(revenueCommission.amountCents, data.revenueThisMonth.currency)} {' '}{t('من أصل')}{' '}
                    {formatCents(data.revenueThisMonth.grossCents, data.revenueThisMonth.currency)} {' '}{t('من مدفوعات العملاء.')}{' '}</p>
                ) : null}
              </>
            )}
            <Link to="/settings" className="mt-3 inline-block text-xs font-semibold text-red hover:text-white">
              {' '}{t('عدّل الإعدادات')}{' '}</Link>
          </div>
        </Card>
      </div>

      <div className="reveal grid gap-4 lg:grid-cols-3">
        <Card>
          <CardHeader label={t('محتاج انتباهك')} />
          <div className="px-5 pb-5">
            {!data ? (
              <div className="mt-4 space-y-3">
                <Skeleton className="h-10 w-full" />
                <Skeleton className="h-10 w-full" />
              </div>
            ) : (
              <div className="mt-4 space-y-4">
                <QueueLine
                  label={t('طلبات المدربين')}
                  read={data.pendingApplications}
                  linkLabel={t('افتح الطلبات')}
                  to="/applications"
                />
                <QueueLine
                  label={t('إيصالات الاشتراك')}
                  read={data.pendingReceipts}
                  linkLabel={t('افتح الإيصالات')}
                  to="/receipts"
                />
              </div>
            )}
          </div>
        </Card>

        <Card>
          <CardHeader label={t('آخر المدفوعات')} action={<Link to="/money" className={LINK_CLASS}>{t('افتح المدفوعات')}</Link>} />
          <div className="px-5 pb-5">
            {!data ? (
              <div className="mt-4 space-y-2">
                {Array.from({ length: 3 }, (_, index) => (
                  <Skeleton key={index} className="h-9 w-full" />
                ))}
              </div>
            ) : (
              <LatestMoney read={data.latestPayments} />
            )}
          </div>
        </Card>

        <Card>
          <CardHeader label={t('أعلى المدربين إيرادًا')} action={<Link to="/money" className={LINK_CLASS}>{t('افتح المدفوعات')}</Link>} />
          <div className="px-5 pb-5">
            {!data ? (
              <div className="mt-4 space-y-2">
                {Array.from({ length: 3 }, (_, index) => (
                  <Skeleton key={index} className="h-9 w-full" />
                ))}
              </div>
            ) : (
              <TopCoaches read={data.topCoaches} />
            )}
          </div>
        </Card>
      </div>
    </div>
  );
}

function QueueLine({ label, read, linkLabel, to }: { label: string; read: CountRead; linkLabel: string; to: string }) {
  return (
    <div>
      <div className="flex items-start justify-between gap-3">
        <div>
          <p className="text-[11px] text-fg-dim">{label}</p>
          {read.state === 'ok' ? (
            read.count > 0 ? (
              <p className="stat-value mt-1 text-fg">
                <CountUp value={read.count} />
              </p>
            ) : (
              <p className="mt-1 text-sm font-semibold text-fg-dim">{t('لا شيء بانتظار المراجعة')}</p>
            )
          ) : (
            <p className="mt-1 text-sm font-semibold text-gold">{t('تعذّرت قراءته')}</p>
          )}
          {read.state === 'ok' && read.count > 0 ? (
            <p className="text-[11px] text-fg-dim">{t('بانتظار قرار')}</p>
          ) : null}
        </div>
        {read.state === 'ok' && read.count > 0 ? (
          <Link to={to} className={LINK_CLASS}>
            {linkLabel}
          </Link>
        ) : null}
      </div>
      {read.state === 'unreadable' ? (
        <p className="mt-1 text-[11px] leading-relaxed text-fg-dim">{read.reason}</p>
      ) : null}
    </div>
  );
}

function LatestMoney({ read }: { read: { state: 'ok'; rows: PaymentRow[] } | { state: 'unreadable'; reason: string } }) {
  if (read.state === 'unreadable') {
    return <p className="mt-3 text-[13px] leading-relaxed text-fg-secondary">{read.reason}</p>;
  }
  if (read.rows.length === 0) {
    return <p className="mt-3 text-[13px] text-fg-secondary">{t('لا توجد دفعة مسجّلة بعد.')}</p>;
  }
  return (
    <ul className="mt-3 divide-y divide-white/5">
      {read.rows.map((row) => (
        <li key={row.id} className="flex items-start justify-between gap-3 py-2.5">
          <div className="min-w-0 flex-1">
            <p className="truncate text-[13px] text-fg">{row.clientName ?? t('اسم العميل غير مقروء')}</p>
            {row.coachName ? <p className="truncate text-[11px] text-fg-dim">{t('المدرب')}{' '}{row.coachName}</p> : null}
            {row.planName ? <p className="truncate text-[11px] text-fg-dim">{row.planName}</p> : null}
          </div>
          <div className="flex shrink-0 flex-col items-end gap-1">
            <p className="num text-[13px] font-semibold text-fg">{formatCents(row.amountCents, row.currency)}</p>
            <p className="text-[11px] text-fg-dim">{formatDay(row.createdAt)}</p>
            <Badge tone={PAYMENT_TONE[row.status]}>{statusWord(row.status)}</Badge>
          </div>
        </li>
      ))}
    </ul>
  );
}

function TopCoaches({ read }: { read: { state: 'ok'; rows: CoachEarningRow[] } | { state: 'unreadable'; reason: string } }) {
  if (read.state === 'unreadable') {
    return <p className="mt-3 text-[13px] leading-relaxed text-fg-secondary">{read.reason}</p>;
  }
  if (read.rows.length === 0) {
    return <p className="mt-3 text-[13px] text-fg-secondary">{t('لا يوجد مدرب عليه إيراد مسجّل بعد.')}</p>;
  }
  return (
    <ol className="mt-3 space-y-2.5">
      {read.rows.map((row, index) => (
        <li key={row.coachId} className="flex items-center gap-3">
          <span className="num w-4 text-[11px] text-fg-dim">{index + 1}</span>
          <div className="min-w-0 flex-1">
            <p className="truncate text-[13px] text-fg">{row.name}</p>
            <p className="text-[11px] text-fg-dim">
              {counted(row.paymentCount, 'payment')} {' '}{t('مدفوعة')}{' '}</p>
          </div>
          <p className="num shrink-0 text-[13px] font-semibold text-fg">{formatCents(row.grossCents, row.currency)}</p>
        </li>
      ))}
    </ol>
  );
}
