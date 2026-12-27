import { useQuery } from '@tanstack/react-query';
import { Link } from 'react-router-dom';
import { useIdentity } from '../../app/identity';
import { coachOverview } from '../../data/overviewCoach';
import { formatCents } from '../../domain/money';
import { Button } from '../../ui/Button';
import { Card, CardHeader } from '../../ui/Card';
import { EmptyState } from '../../ui/EmptyState';
import { ScreenHeader } from '../../ui/ScreenHeader';
import { StatCard, StatCardSkeleton } from '../../ui/StatCard';
import { t, tt } from '../../lib/copy';

/**
 * What a coach sees first: his own people and his own money.
 *
 * No platform totals, no other coach's numbers, nothing he could not read from
 * the tables himself. The screens behind the numbers are the same screens the
 * admin uses, scoped by the policies rather than by a second code path.
 */
export default function CoachOverview() {
  const identity = useIdentity();
  const overview = useQuery({
    queryKey: ['coach-overview', identity.userId],
    queryFn: () => coachOverview(identity.userId),
  });

  const name = identity.fullName?.trim();

  return (
    <div className="space-y-6">
      <ScreenHeader
        eyebrow={t('الرئيسية')}
        title={name ? tt`أهلًا ${name}` : t('أهلًا بيك')}
        subtitle={t('عملاؤك واشتراكاتك ومدفوعات هذا الشهر.')}
      />

      {overview.isError ? (
        <EmptyState
          icon="alert"
          title={t('تعذّرت قراءة أرقامك')}
          body={String(overview.error)}
          action={
            <Button variant="secondary" onClick={() => void overview.refetch()}>
              {' '}{t('أعد المحاولة')}{' '}</Button>
          }
        />
      ) : (
        <div className="grid gap-3 sm:grid-cols-2 lg:grid-cols-4">
          {overview.isPending ? (
            Array.from({ length: 4 }, (_, index) => <StatCardSkeleton key={index} />)
          ) : (
            <>
              <StatCard label={t('عملاؤك')} value={overview.data.clients} hint={t('الناس التي ليهم اشتراك معاك')} />
              <StatCard label={t('اشتراكات نشطة')} value={overview.data.activeSubscriptions} hint={t('اشتراك حالته نشط')} />
              <StatCard
                label={t('مدفوعات هذا الشهر')}
                value={formatCents(overview.data.paidThisMonthCents, overview.data.currency)}
                hint={tt`${overview.data.paidThisMonthCount} دفعة مدفوعة`}
              />
              <StatCard label={t('خططك')} value={overview.data.plans} hint={t('خطة معروضة على حسابك')} />
            </>
          )}
        </div>
      )}

      <div className="grid gap-4 sm:grid-cols-2">
        <Card>
          <CardHeader label={t('انتقل إلى')} />
          <div className="space-y-2.5 px-5 pb-5 pt-3">
            <Link to="/clients" className="block rounded-inner border border-hairline px-4 py-3 transition-colors hover:border-hairline-strong">
              <p className="text-[13px] font-semibold text-fg">{t('عملاؤك')}</p>
              <p className="mt-1 text-[11.5px] text-fg-dim">{t('كل عميل ليه اشتراك معاك، وحالته وآخر نشاطه.')}</p>
            </Link>
            <Link to="/subscriptions" className="block rounded-inner border border-hairline px-4 py-3 transition-colors hover:border-hairline-strong">
              <p className="text-[13px] font-semibold text-fg">{t('اشتراكاتك')}</p>
              <p className="mt-1 text-[11.5px] text-fg-dim">{t('الاشتراكات التي تحتك، والفترة الباقية لكل واحد.')}</p>
            </Link>
          </div>
        </Card>

        <Card>
          <CardHeader label={t('عن الصلاحيات')} />
          <div className="px-5 pb-5 pt-3">
            <p className="text-[12.5px] leading-relaxed text-fg-secondary">
              {' '}{t('حسابك بيشوف عملاؤه هو فقط. الشاشات التي للأدمن — الحسابات، الإعدادات، طلبات المدربين، الإيصالات، والإشعارات — لا تظهر لك، ولو فتحت رابطها بنفسك لن تجد فيها شيئًا، لأن قاعدة البيانات ترفض إرجاع صفوف ليست لك.')}{' '}</p>
          </div>
        </Card>
      </div>
    </div>
  );
}
