import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { Link, useParams } from 'react-router-dom';
import { clientDetail } from '../../data/clientDetail';
import { setAccountStatus } from '../../data/people';
import { activityLabel } from '../../data/activity';
import { formatCents } from '../../domain/money';
import { periodLabel, SUBSCRIPTION_STATUS_LABELS, SUBSCRIPTION_STATUS_TONE } from '../../domain/subscription';
import { formatDay, formatTimestamp, relativeDay } from '../../lib/format';
import { Avatar } from '../../ui/Avatar';
import { Badge } from '../../ui/Badge';
import { Button } from '../../ui/Button';
import { Card, CardHeader } from '../../ui/Card';
import { DetailMissing, DetailRow, DetailSection, DetailSections } from '../../ui/Detail';
import { EmptyState } from '../../ui/EmptyState';
import { ScreenHeader } from '../../ui/ScreenHeader';
import { Skeleton } from '../../ui/Skeleton';
import { t, tt } from '../../lib/copy';

const GOAL_LABELS: Record<string, string> = {
  get lose_weight() {
    return t('خسارة وزن');
  },
  get build_muscle() {
    return t('بناء عضل');
  },
  get get_in_shape() {
    return t('شد الجسم');
  },
  get general_fitness() {
    return t('لياقة عامة');
  },
};

const EXPERIENCE_LABELS: Record<string, string> = {
  get beginner() {
    return t('مبتدئ');
  },
  get intermediate() {
    return t('متوسط');
  },
  get advanced() {
    return t('متقدم');
  },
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
  const queryClient = useQueryClient();
  const detail = useQuery({ queryKey: ['client', clientId], queryFn: () => clientDetail(clientId), enabled: clientId !== '' });
  // Suspending is the API's decision: it refuses the account on sign-in and on
  // every authenticated call, so the button only asks.
  const suspension = useMutation({
    mutationFn: (suspended: boolean) => setAccountStatus(clientId, suspended),
    onSuccess: () => {
      void queryClient.invalidateQueries({ queryKey: ['client', clientId] });
      void queryClient.invalidateQueries({ queryKey: ['clients'] });
      void queryClient.invalidateQueries({ queryKey: ['accounts'] });
    },
  });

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
        <ScreenHeader eyebrow={t('العملاء')} title={t('العميل')} subtitle={t('ملف العميل.')} />
        <EmptyState
          icon="alert"
          title={detail.error ? t('تعذّرت قراءة العميل') : t('لا يوجد عميل بالرقم ده')}
          body={
            detail.error
              ? String(detail.error)
              : t('لا يوجد صف بالرقم ده، أو الحساب التي فاتح غير مسموح له يقراه. المدرب بيشوف عملاءه هو فقط.')
          }
          action={
            <Link to="/clients">
              <Button variant="secondary">{t('رجوع للعملاء')}</Button>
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
          {' '}{t('← العملاء')}{' '}</Link>
        <ScreenHeader
          eyebrow={t('عميل')}
          title={client.name ?? t('بدون اسم')}
          avatar={<Avatar name={client.name ?? '?'} src={client.avatarUrl} size={64} />}
          subtitle={
            subscription
              ? tt`${subscription.planName ?? t('خطة من غير اسم')} مع ${subscription.coachName ?? t('مدرب من غير اسم')}`
              : t('لا يوجد اشتراك على هذا العميل، فلا مدرب مرتبط به.')
          }
          actions={
            <div className="flex items-center gap-2">
              {client.status === 'suspended' ? <Badge tone="red">{t('الحساب موقوف')}</Badge> : null}
              {subscription ? (
                <Badge tone={SUBSCRIPTION_STATUS_TONE[subscription.status]}>{SUBSCRIPTION_STATUS_LABELS[subscription.status]}</Badge>
              ) : (
                <Badge tone="neutral">{t('بدون مدرب')}</Badge>
              )}
              <Button
                variant={client.status === 'suspended' ? 'primary' : 'secondary'}
                disabled={suspension.isPending}
                onClick={() => suspension.mutate(client.status !== 'suspended')}
              >
                {client.status === 'suspended' ? t('رجّع الحساب') : t('وقف الحساب')}
              </Button>
            </div>
          }
        />
      </div>

      <div className="grid gap-4 lg:grid-cols-[1fr_1fr]">
        <Card>
          <CardHeader label={t('بيانات العميل')} />
          <DetailSections>
            <DetailSection label={t('التواصل')}>
              <DetailRow label={t('الموبايل')}>
                {client.phone ? (
                  <span dir="ltr" className="num inline-block">
                    {client.phone}
                  </span>
                ) : (
                  <DetailMissing>{t('لا يوجد رقم على الحساب')}</DetailMissing>
                )}
              </DetailRow>
              <DetailRow label={t('انضم')}>{formatDay(client.joinedAt)}</DetailRow>
            </DetailSection>
            <DetailSection label={lastSeenAvailable ? t('آخر نشاط') : t('آخر نشاط في التطبيق')}>
              <DetailRow label={t('آخر حركة')}>
                {client.lastSeenAt ? (
                  <span title={formatTimestamp(client.lastSeenAt)}>{t('فتح التطبيق')}{' '}{relativeDay(client.lastSeenAt)}</span>
                ) : client.activity ? (
                  <span title={formatTimestamp(client.activity.at)}>
                    {activityLabel(client.activity)} · {relativeDay(client.activity.at)}
                  </span>
                ) : (
                  <DetailMissing>{t('لا يوجد نشاط مسجّل')}</DetailMissing>
                )}
              </DetailRow>
              {!lastSeenAvailable ? (
                <DetailRow label={t('ملاحظة')}>
                  <span className="text-[12px] leading-relaxed text-fg-dim">
                    {' '}{t('السجل ده مبني على التي أُنشئ في قاعدة البيانات (تمرين، صورة أكل، فيديو، رسالة). خانة «فتح التطبيق» بتبدأ تشتغل بعد ملف')}{' '}<span dir="ltr">25-last-seen.sql</span> {' '}{t('والتطبيقات تكتب فيها.')}{' '}</span>
                </DetailRow>
              ) : null}
            </DetailSection>
          </DetailSections>
        </Card>

        <Card>
          <CardHeader label={t('الاشتراك')} />
          {subscription ? (
            <DetailSections>
              <DetailSection label={t('التفاصيل')}>
                <DetailRow label={t('المدرب')}>
                  <Link to={`/coaches/${subscription.coachId}`} className="text-fg hover:text-red">
                    {subscription.coachName ?? t('مدرب من غير اسم')}
                  </Link>
                </DetailRow>
                <DetailRow label={t('الخطة')}>{subscription.planName ?? <DetailMissing>{t('الخطة غير موجودة')}</DetailMissing>}</DetailRow>
                <DetailRow label={t('القيمة')} mono>
                  {subscription.priceCents === null ? <DetailMissing>{t('لا يوجد سعر')}</DetailMissing> : formatCents(subscription.priceCents, subscription.currency)}
                </DetailRow>
                <DetailRow label={t('الحالة')}>
                  <Badge tone={SUBSCRIPTION_STATUS_TONE[subscription.status]}>{SUBSCRIPTION_STATUS_LABELS[subscription.status]}</Badge>
                </DetailRow>
                <DetailRow label={t('بدأ')}>
                  {subscription.startedAt ? formatDay(subscription.startedAt) : <DetailMissing>{t('لم يبدأ')}</DetailMissing>}
                </DetailRow>
                <DetailRow label={t('الفترة')}>{periodLabel(subscription.periodEnd)}</DetailRow>
              </DetailSection>
              {goal ? (
                <DetailSection label={t('الهدف')}>
                  <DetailRow label={t('الهدف')}>{GOAL_LABELS[goal.goal] ?? goal.goal}</DetailRow>
                  <DetailRow label={t('المستوى')}>
                    {goal.experience ? EXPERIENCE_LABELS[goal.experience] ?? goal.experience : <DetailMissing>{t('غير محدد')}</DetailMissing>}
                  </DetailRow>
                  <DetailRow label={t('أيام الأسبوع')}>
                    {goal.daysPerWeek === null ? <DetailMissing>{t('غير محدد')}</DetailMissing> : tt`${goal.daysPerWeek} أيام`}
                  </DetailRow>
                  <DetailRow label={t('الاستبيان')}>
                    {goal.completedAt ? tt`اكتمل ${formatDay(goal.completedAt)}` : <DetailMissing>{t('لم يكتمل')}</DetailMissing>}
                  </DetailRow>
                </DetailSection>
              ) : null}
            </DetailSections>
          ) : (
            <div className="px-5 py-6">
              <p className="text-[13px] leading-relaxed text-fg-secondary">
                {' '}{t('هذا العميل غير مشترك مع أي مدرب. لا خطة ولا مدفوعات، وهذا ليس خطأ في الشاشة: لا يوجد صف اشتراك في قاعدة البيانات.')}{' '}</p>
            </div>
          )}
        </Card>
      </div>

      <Card>
        <CardHeader label={t('المدفوعات')} action={<span className="num text-[11px] text-fg-dim">{payments.length} {' '}{t('دفعة')}</span>} />
        <div className="px-5 pb-5 pt-3">
          {payments.length === 0 ? (
            <p className="rounded-inner border border-hairline px-4 py-6 text-center text-[12.5px] text-fg-dim">
              {' '}{t('لا يوجد دفعات مسجّلة على العميل ده.')}{' '}</p>
          ) : (
            <div className="table-frame">
              <table className="data-table">
                <thead>
                  <tr>
                    <th>{t('التاريخ')}</th>
                    <th>{t('القيمة')}</th>
                    <th>{t('الحالة')}</th>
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
