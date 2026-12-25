import type { CSSProperties } from 'react';
import { Link } from 'react-router-dom';
import { useQuery } from '@tanstack/react-query';
import { useIdentity } from '../../app/identity';
import CoachOverview from './CoachOverview';
import { KpiCard, KpiCardSkeleton } from './KpiCard';
import { RevenuePanel } from './RevenuePanel';
import { loadOverview, type OverviewData } from '../../data/overview';
import { formatMonthName } from '../../domain/money';
import { counted } from '../../lib/arabic';
import { t, tt } from '../../lib/copy';
import { Button } from '../../ui/Button';
import { EmptyState } from '../../ui/EmptyState';

/** The month before the one the API returned last, for the revenue comparison. */
function previousMonth(months: OverviewData['months'], last: OverviewData['months'][number]) {
  const [year, month] = last.month.split('-').map(Number);
  const key = month === 1 ? `${year - 1}-12` : `${year}-${String(month - 1).padStart(2, '0')}`;
  return months.find((row) => row.month === key) ?? null;
}

/** "صباح الخير" before noon, "مساء الخير" after it. */
function greeting(): string {
  return new Date().getHours() < 12 ? t('صباح الخير') : t('مساء الخير');
}

/** The whole pounds of an amount, without the currency: the unit sits beside it. */
function pounds(cents: number): string {
  return new Intl.NumberFormat('en-GB', { maximumFractionDigits: 0 }).format(cents / 100);
}

/**
 * One console, two scopes: a coach's overview is his own numbers, an admin's is
 * the platform's. The split is a component boundary so the admin screen's hooks
 * never sit after a conditional return.
 */
export default function OverviewPage() {
  const identity = useIdentity();
  if (identity.role === 'coach') return <CoachOverview />;
  return <AdminOverview />;
}

function AdminOverview() {
  const identity = useIdentity();
  const overview = useQuery({ queryKey: ['overview'], queryFn: loadOverview });

  if (overview.isError) {
    return (
      <EmptyState
        title={t('تعذّرت قراءة المنصة')}
        body={overview.error.message}
        action={
          <Button variant="secondary" onClick={() => void overview.refetch()}>
            {' '}{t('أعد المحاولة')}{' '}
          </Button>
        }
      />
    );
  }

  const data = overview.data;
  const name = identity.fullName?.trim() || identity.email || t('حساب');

  return (
    <div className="space-y-[15px]">
      <header>
        <div className="flex items-center gap-2.5">
          <span aria-hidden className="h-6 w-[3px] rounded-full bg-red" />
          <h1 className="display-title text-[27px] text-fg">{t('نظرة عامة')}</h1>
        </div>
        <p className="mt-2 text-[13px] font-semibold text-[#e9e9ea]">{tt`${greeting()}، ${name} 👋`}</p>
        <p className="mt-1 text-[11px] text-fg-dim">{t('إليك ملخص أداء المنصة اليوم')}</p>
      </header>

      <div className="stagger grid gap-[15px] sm:grid-cols-2 xl:grid-cols-3">
        {!data ? (
          Array.from({ length: 3 }, (_, index) => <KpiCardSkeleton key={index} />)
        ) : (
          <>
            <RevenueCard data={data} />
            <KpiCard
              label={t('الاشتراكات النشطة')}
              icon="card"
              value={data.subscriptionsLookBlocked ? t('محجوب') : String(data.activeSubscriptions)}
              chip={
                data.pendingSubscriptions > 0
                  ? tt`${data.pendingSubscriptions} تحت المراجعة`
                  : t('لا شيء تحت المراجعة')
              }
              wave={1}
            />
            <KpiCard
              label={t('العملاء')}
              icon="users"
              value={String(data.clients)}
              chip={counted(data.coaches, 'coach')}
              wave={2}
            />
          </>
        )}
      </div>

      {data ? (
        <div className="reveal">
          <RevenuePanel months={data.months} />
        </div>
      ) : (
        <div className="surface-raised h-[240px] animate-pulse rounded-card" />
      )}

      {/* What needs attention, as numbers with a door to the list behind each
          one. The lists themselves are pages: the newest members on the clients
          page, the coaches' ranking on the coaches page. */}
      <section className="reveal" style={{ '--i': 1 } as CSSProperties}>
        <div className="surface-raised rounded-card px-4 pb-4 pt-3.5">
          <div className="flex items-center gap-2.5">
            <span aria-hidden className="h-5 w-[3px] rounded-full bg-red" />
            <span className="text-[13px] font-bold text-fg">{t('محتاج انتباهك')}</span>
          </div>

          {data ? (
            <div className="mt-3 grid gap-[10px] sm:grid-cols-2 xl:grid-cols-4">
              <AttentionTile
                label={t('إيصالات مستنية المراجعة')}
                value={data.receiptsWaiting}
                to="/receipts"
              />
              <AttentionTile
                label={t('اشتراكات تحت المراجعة')}
                value={data.pendingSubscriptions}
                to="/subscriptions"
              />
              <AttentionTile label={t('حسابات موقوفة')} value={data.suspendedUsers} to="/people" />
              <AttentionTile label={t('تسجيلات هذا الأسبوع')} value={data.signupsThisWeek} />
            </div>
          ) : (
            <div className="mt-3 h-[74px] animate-pulse rounded-[14px] bg-white/[0.04]" />
          )}

          <p className="mt-3 text-[11.5px] text-fg-dim">
            {t('أحدث الأعضاء في صفحة العملاء، وترتيب المدربين في صفحة المدربين.')}{' '}
            <Link to="/clients" className="font-semibold text-red hover:underline">
              {t('العملاء')}
            </Link>
            {' · '}
            <Link to="/coaches" className="font-semibold text-red hover:underline">
              {t('المدربون')}
            </Link>
          </p>
        </div>
      </section>
    </div>
  );
}

/** The month's money, and how it moved against the month before it. */
function RevenueCard({ data }: { data: OverviewData }) {
  const last = data.months[data.months.length - 1] ?? null;
  const before = last ? previousMonth(data.months, last) : null;

  const chip = !last
    ? t('لا مدفوعات مسجّلة بعد')
    : before === null || before.grossCents === 0
      ? t('أول شهر فيه مدفوعات')
      : last.grossCents >= before.grossCents
        ? tt`↑ ${Math.round(((last.grossCents - before.grossCents) / before.grossCents) * 100)}% عن ${formatMonthName(`${before.month}-01`)}`
        : tt`↓ ${Math.round(((before.grossCents - last.grossCents) / before.grossCents) * 100)}% عن ${formatMonthName(`${before.month}-01`)}`;

  return (
    <KpiCard
      label={t('إيرادات الشهر')}
      icon="coins"
      value={last ? pounds(last.grossCents) : '—'}
      unit={last ? t('ج.م') : ''}
      chip={chip}
      wave={0}
    />
  );
}

/** One number that needs a person, and the page where the list behind it lives. */
function AttentionTile({ label, value, to }: { label: string; value: number; to?: string }) {
  const body = (
    <div className="rounded-[14px] border border-hairline bg-white/[0.02] px-3 py-2.5">
      <p className="num text-[20px] font-bold leading-none text-fg" dir="ltr">
        {value}
      </p>
      <p className="mt-1.5 text-[11.5px] text-fg-secondary">{label}</p>
    </div>
  );
  return to ? (
    <Link to={to} className="block transition-colors duration-150 hover:opacity-90">
      {body}
    </Link>
  ) : (
    body
  );
}
