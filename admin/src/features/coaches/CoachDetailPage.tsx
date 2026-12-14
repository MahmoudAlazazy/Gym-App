import { useQuery } from '@tanstack/react-query';
import { Link, useParams } from 'react-router-dom';
import { coachDetail } from '../../data/coachDetail';
import { activityLabel } from '../../data/activity';
import { formatCents } from '../../domain/money';
import { periodLabel, SUBSCRIPTION_STATUS_LABELS, SUBSCRIPTION_STATUS_TONE } from '../../domain/subscription';
import { formatDay, formatTimestamp, relativeDay } from '../../lib/format';
import { Badge } from '../../ui/Badge';
import { Button } from '../../ui/Button';
import { Card, CardHeader } from '../../ui/Card';
import { DetailMissing, DetailRow, DetailSection, DetailSections } from '../../ui/Detail';
import { EmptyState } from '../../ui/EmptyState';
import { ScreenHeader } from '../../ui/ScreenHeader';
import { Skeleton } from '../../ui/Skeleton';
import { StatCard } from '../../ui/StatCard';

/** One coach: his numbers, his plans, and the people under him. */
export default function CoachDetailPage() {
  const { coachId = '' } = useParams();
  const detail = useQuery({ queryKey: ['coach', coachId], queryFn: () => coachDetail(coachId), enabled: coachId !== '' });

  if (detail.isPending) {
    return (
      <div className="space-y-4">
        <Skeleton className="h-8 w-48" />
        <Skeleton className="h-24 w-full rounded-card" />
        <Skeleton className="h-64 w-full rounded-card" />
      </div>
    );
  }

  if (detail.error || !detail.data) {
    return (
      <div className="space-y-6">
        <ScreenHeader eyebrow="المدربين" title="المدرب" subtitle="ملف المدرب." />
        <EmptyState
          icon="alert"
          title={detail.error ? 'تعذّرت قراءة المدرب' : 'لا يوجد مدرب بالرقم ده'}
          body={
            detail.error
              ? String(detail.error)
              : 'لا يوجد صف بالرقم ده في جدول المدربين، أو الحساب التي فاتح غير مسموح له يقراه.'
          }
          action={
            <Link to="/coaches">
              <Button variant="secondary">رجوع للمدربين</Button>
            </Link>
          }
        />
      </div>
    );
  }

  const { coach, plans, clients, earnings, activeSubscriptions, lastSeenAvailable } = detail.data;
  const activityColumn = lastSeenAvailable ? 'آخر نشاط' : 'آخر نشاط (من غير فتح التطبيق)';

  return (
    <div className="space-y-6">
      <div>
        <Link to="/coaches" className="text-[12px] text-fg-dim hover:text-fg">
          ← المدربين
        </Link>
        <ScreenHeader
          eyebrow="مدرب"
          title={coach.name}
          subtitle={coach.headline ?? 'لا يوجد وصف على الملف.'}
          actions={
            <div className="flex items-center gap-2">
              <Badge tone={coach.isListed ? 'green' : 'neutral'}>{coach.isListed ? 'ظاهر في الدليل' : 'غير ظاهر'}</Badge>
            </div>
          }
        />
      </div>

      <div className="grid gap-3 sm:grid-cols-2 lg:grid-cols-4">
        <StatCard label="عملاء" value={clients.length} hint="الناس التي ليهم اشتراك معاه" />
        <StatCard label="اشتراكات نشطة" value={activeSubscriptions} hint="اشتراك حالته نشط" />
        <StatCard
          label="إجمالي المدفوعات"
          value={earnings === null ? 'غير متاح' : formatCents(earnings.grossCents, earnings.currency)}
          tone={earnings === null ? 'muted' : 'default'}
          hint={earnings === null ? 'قراءة الإيرادات غير مسموحة للحساب ده' : `${earnings.paymentCount} دفعة مسجّلة`}
        />
        <StatCard label="التقييم" value={`${coach.rating} / 5`} hint={`${coach.reviewsCount} تقييم`} />
      </div>

      <div className="grid gap-4 lg:grid-cols-[1fr_1fr]">
        <Card>
          <CardHeader label="بيانات المدرب" />
          <DetailSections>
            <DetailSection label="الملف">
              <DetailRow label="المدينة">{coach.city ?? <DetailMissing>غير مذكورة</DetailMissing>}</DetailRow>
              <DetailRow label="التخصص">{coach.specialty ?? <DetailMissing>غير مذكور</DetailMissing>}</DetailRow>
              <DetailRow label="سنين الخبرة">
                {coach.yearsExperience === null ? <DetailMissing>غير مذكورة</DetailMissing> : `${coach.yearsExperience} سنة`}
              </DetailRow>
              <DetailRow label="قدّم">
                {coach.appliedAt ? formatDay(coach.appliedAt) : <DetailMissing>لا يوجد تاريخ</DetailMissing>}
              </DetailRow>
            </DetailSection>
            <DetailSection label="نبذة">
              <DetailRow label="الوصف">
                {coach.bio ? (
                  <span className="block border-s-2 border-red/50 ps-3 leading-relaxed">{coach.bio}</span>
                ) : (
                  <DetailMissing>لا يوجد وصف مكتوب.</DetailMissing>
                )}
              </DetailRow>
            </DetailSection>
          </DetailSections>
        </Card>

        <Card>
          <CardHeader label="خططه" action={<span className="num text-[11px] text-fg-dim">{plans.length} خطة</span>} />
          <div className="px-5 pb-5 pt-3">
            {plans.length === 0 ? (
              <p className="rounded-inner border border-hairline px-4 py-6 text-center text-[12.5px] text-fg-dim">
                لا توجد خطط على هذا المدرب. أي لا يوجد اشتراك يمكن إبرامه معه.
              </p>
            ) : (
              <div className="table-frame">
                <table className="data-table">
                  <thead>
                    <tr>
                      <th>الخطة</th>
                      <th>القيمة</th>
                      <th>المدة</th>
                      <th>الحالة</th>
                    </tr>
                  </thead>
                  <tbody>
                    {plans.map((plan) => (
                      <tr key={plan.id}>
                        <td className="font-medium text-fg">{plan.name}</td>
                        <td className="num whitespace-nowrap text-fg-secondary">{formatCents(plan.priceCents, plan.currency)}</td>
                        <td className="whitespace-nowrap text-fg-secondary">
                          {plan.intervalMonths === 1 ? 'كل شهر' : `كل ${plan.intervalMonths} شهور`}
                        </td>
                        <td>
                          <Badge tone={plan.isActive ? 'green' : 'neutral'}>{plan.isActive ? 'متاحة' : 'مقفولة'}</Badge>
                        </td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
            )}
          </div>
        </Card>
      </div>

      <Card>
        <CardHeader label="عملاؤه" action={<span className="num text-[11px] text-fg-dim">{clients.length} عميل</span>} />
        <div className="px-5 pb-5 pt-3">
          {clients.length === 0 ? (
            <p className="rounded-inner border border-hairline px-4 py-6 text-center text-[12.5px] text-fg-dim">
              لا يوجد عميل تحت المدرب ده لحد الآن.
            </p>
          ) : (
            <div className="table-frame">
              <table className="data-table">
                <thead>
                  <tr>
                    <th>العميل</th>
                    <th>الخطة</th>
                    <th>الحالة</th>
                    <th>الفترة</th>
                    <th>{activityColumn}</th>
                  </tr>
                </thead>
                <tbody>
                  {clients.map((client) => (
                    <tr key={client.id}>
                      <td>
                        <Link to={`/clients/${client.id}`} className="font-medium text-fg hover:text-red">
                          {client.name ?? 'من غير اسم'}
                        </Link>
                      </td>
                      <td className="text-fg-secondary">{client.planName ?? '—'}</td>
                      <td>
                        <Badge tone={SUBSCRIPTION_STATUS_TONE[client.subscriptionStatus]}>
                          {SUBSCRIPTION_STATUS_LABELS[client.subscriptionStatus]}
                        </Badge>
                      </td>
                      <td className="whitespace-nowrap text-fg-dim">
                        {client.subscriptionStatus === 'active' ? periodLabel(client.periodEnd) : '—'}
                      </td>
                      <td className="whitespace-nowrap text-fg-dim">
                        {client.lastSeenAt ? (
                          `فتح التطبيق ${relativeDay(client.lastSeenAt)}`
                        ) : client.activity ? (
                          <span title={formatTimestamp(client.activity.at)}>
                            {activityLabel(client.activity)} · {relativeDay(client.activity.at)}
                          </span>
                        ) : (
                          'لا يوجد نشاط مسجّل'
                        )}
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          )}
        </div>
      </Card>
    </div>
  );
}
