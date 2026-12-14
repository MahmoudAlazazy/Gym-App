import { useQuery } from '@tanstack/react-query';
import { Link, useParams } from 'react-router-dom';
import { clientDetail } from '../../data/clientDetail';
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

const GOAL_LABELS: Record<string, string> = {
  lose_weight: 'خسارة وزن',
  build_muscle: 'بناء عضل',
  get_in_shape: 'شد الجسم',
  general_fitness: 'لياقة عامة',
};

const EXPERIENCE_LABELS: Record<string, string> = {
  beginner: 'مبتدئ',
  intermediate: 'متوسط',
  advanced: 'متقدم',
};

/**
 * One client: who he is, who he is under, what he has paid, and when he was last
 * in the app.
 *
 * A coach reaches his own clients and nobody else's, and that is the database's
 * answer, not this screen's: a client id that is not his returns no profile.
 */
export default function ClientDetailPage() {
  const { clientId = '' } = useParams();
  const detail = useQuery({ queryKey: ['client', clientId], queryFn: () => clientDetail(clientId), enabled: clientId !== '' });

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
        <ScreenHeader eyebrow="العملاء" title="العميل" subtitle="ملف العميل." />
        <EmptyState
          icon="alert"
          title={detail.error ? 'تعذّرت قراءة العميل' : 'لا يوجد عميل بالرقم ده'}
          body={
            detail.error
              ? String(detail.error)
              : 'لا يوجد صف بالرقم ده، أو الحساب التي فاتح غير مسموح له يقراه. المدرب بيشوف عملاءه هو فقط.'
          }
          action={
            <Link to="/clients">
              <Button variant="secondary">رجوع للعملاء</Button>
            </Link>
          }
        />
      </div>
    );
  }

  const { client, subscription, payments, goal, lastSeenAvailable } = detail.data;

  return (
    <div className="space-y-6">
      <div>
        <Link to="/clients" className="text-[12px] text-fg-dim hover:text-fg">
          ← العملاء
        </Link>
        <ScreenHeader
          eyebrow="عميل"
          title={client.name ?? 'بدون اسم'}
          subtitle={
            subscription
              ? `${subscription.planName ?? 'خطة من غير اسم'} مع ${subscription.coachName ?? 'مدرب من غير اسم'}`
              : 'لا يوجد اشتراك على هذا العميل، فلا مدرب مرتبط به.'
          }
          actions={
            subscription ? (
              <Badge tone={SUBSCRIPTION_STATUS_TONE[subscription.status]}>{SUBSCRIPTION_STATUS_LABELS[subscription.status]}</Badge>
            ) : (
              <Badge tone="neutral">بدون مدرب</Badge>
            )
          }
        />
      </div>

      <div className="grid gap-4 lg:grid-cols-[1fr_1fr]">
        <Card>
          <CardHeader label="بيانات العميل" />
          <DetailSections>
            <DetailSection label="التواصل">
              <DetailRow label="الموبايل">
                {client.phone ? (
                  <span dir="ltr" className="num inline-block">
                    {client.phone}
                  </span>
                ) : (
                  <DetailMissing>لا يوجد رقم على الحساب</DetailMissing>
                )}
              </DetailRow>
              <DetailRow label="انضم">{formatDay(client.joinedAt)}</DetailRow>
            </DetailSection>
            <DetailSection label={lastSeenAvailable ? 'آخر نشاط' : 'آخر نشاط في التطبيق'}>
              <DetailRow label="آخر حركة">
                {client.lastSeenAt ? (
                  <span title={formatTimestamp(client.lastSeenAt)}>فتح التطبيق {relativeDay(client.lastSeenAt)}</span>
                ) : client.activity ? (
                  <span title={formatTimestamp(client.activity.at)}>
                    {activityLabel(client.activity)} · {relativeDay(client.activity.at)}
                  </span>
                ) : (
                  <DetailMissing>لا يوجد نشاط مسجّل</DetailMissing>
                )}
              </DetailRow>
              {!lastSeenAvailable ? (
                <DetailRow label="ملاحظة">
                  <span className="text-[12px] leading-relaxed text-fg-dim">
                    السجل ده مبني على التي أُنشئ في قاعدة البيانات (تمرين، صورة أكل، فيديو، رسالة). خانة «فتح التطبيق» بتبدأ
                    تشتغل بعد ملف <span dir="ltr">25-last-seen.sql</span> والتطبيقات تكتب فيها.
                  </span>
                </DetailRow>
              ) : null}
            </DetailSection>
          </DetailSections>
        </Card>

        <Card>
          <CardHeader label="الاشتراك" />
          {subscription ? (
            <DetailSections>
              <DetailSection label="التفاصيل">
                <DetailRow label="المدرب">
                  <Link to={`/coaches/${subscription.coachId}`} className="text-fg hover:text-red">
                    {subscription.coachName ?? 'مدرب من غير اسم'}
                  </Link>
                </DetailRow>
                <DetailRow label="الخطة">{subscription.planName ?? <DetailMissing>الخطة غير موجودة</DetailMissing>}</DetailRow>
                <DetailRow label="القيمة" mono>
                  {subscription.priceCents === null ? <DetailMissing>لا يوجد سعر</DetailMissing> : formatCents(subscription.priceCents, subscription.currency)}
                </DetailRow>
                <DetailRow label="الحالة">
                  <Badge tone={SUBSCRIPTION_STATUS_TONE[subscription.status]}>{SUBSCRIPTION_STATUS_LABELS[subscription.status]}</Badge>
                </DetailRow>
                <DetailRow label="بدأ">
                  {subscription.startedAt ? formatDay(subscription.startedAt) : <DetailMissing>لم يبدأ</DetailMissing>}
                </DetailRow>
                <DetailRow label="الفترة">{periodLabel(subscription.periodEnd)}</DetailRow>
              </DetailSection>
              {goal ? (
                <DetailSection label="الهدف">
                  <DetailRow label="الهدف">{GOAL_LABELS[goal.goal] ?? goal.goal}</DetailRow>
                  <DetailRow label="المستوى">
                    {goal.experience ? EXPERIENCE_LABELS[goal.experience] ?? goal.experience : <DetailMissing>غير محدد</DetailMissing>}
                  </DetailRow>
                  <DetailRow label="أيام الأسبوع">
                    {goal.daysPerWeek === null ? <DetailMissing>غير محدد</DetailMissing> : `${goal.daysPerWeek} أيام`}
                  </DetailRow>
                  <DetailRow label="الاستبيان">
                    {goal.completedAt ? `اكتمل ${formatDay(goal.completedAt)}` : <DetailMissing>لم يكتمل</DetailMissing>}
                  </DetailRow>
                </DetailSection>
              ) : null}
            </DetailSections>
          ) : (
            <div className="px-5 py-6">
              <p className="text-[13px] leading-relaxed text-fg-secondary">
                هذا العميل غير مشترك مع أي مدرب. لا خطة ولا مدفوعات، وهذا ليس خطأ في الشاشة: لا يوجد صف اشتراك في قاعدة البيانات.
              </p>
            </div>
          )}
        </Card>
      </div>

      <Card>
        <CardHeader label="المدفوعات" action={<span className="num text-[11px] text-fg-dim">{payments.length} دفعة</span>} />
        <div className="px-5 pb-5 pt-3">
          {payments.length === 0 ? (
            <p className="rounded-inner border border-hairline px-4 py-6 text-center text-[12.5px] text-fg-dim">
              لا يوجد دفعات مسجّلة على العميل ده.
            </p>
          ) : (
            <div className="table-frame">
              <table className="data-table">
                <thead>
                  <tr>
                    <th>التاريخ</th>
                    <th>القيمة</th>
                    <th>الحالة</th>
                  </tr>
                </thead>
                <tbody>
                  {payments.map((payment) => (
                    <tr key={payment.id}>
                      <td className="whitespace-nowrap text-fg-secondary">{formatTimestamp(payment.createdAt)}</td>
                      <td className="num whitespace-nowrap text-fg">{formatCents(payment.amountCents, payment.currency)}</td>
                      <td className="text-fg-secondary">{payment.status}</td>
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
