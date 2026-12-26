import { useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { Link, useParams } from 'react-router-dom';
import { coachDetail } from '../../data/coachDetail';
import { setAccountStatus } from '../../data/people';
import { offerUndo } from '../../lib/undo';
import { activityLabel } from '../../data/activity';
import { formatCents } from '../../domain/money';
import { periodLabel, SUBSCRIPTION_STATUS_LABELS, SUBSCRIPTION_STATUS_TONE } from '../../domain/subscription';
import { ConfirmDialog } from '../../ui/ConfirmDialog';
import { formatDay, formatTimestamp, relativeDay } from '../../lib/format';
import { Avatar } from '../../ui/Avatar';
import { Badge } from '../../ui/Badge';
import { Button } from '../../ui/Button';
import { Card, CardHeader } from '../../ui/Card';
import { DetailMissing, DetailRow, DetailSection, DetailSections } from '../../ui/Detail';
import { EmptyState } from '../../ui/EmptyState';
import { ScreenHeader } from '../../ui/ScreenHeader';
import { Skeleton } from '../../ui/Skeleton';
import { StatCard } from '../../ui/StatCard';
import { t, tt } from '../../lib/copy';
import { counted } from '../../lib/arabic';

/** One coach: his numbers, his plans, and the people under him. */
export default function CoachDetailPage() {
  const { coachId = '' } = useParams();
  // Before any early return: a hook after one changes the hook list between renders.
  const [confirming, setConfirming] = useState(false);
  const queryClient = useQueryClient();
  // The API enforces a suspension; this button only asks for it.
  const suspension = useMutation({
    mutationFn: (suspended: boolean) => setAccountStatus(coachId, suspended),
    onSuccess: (_data, suspended) => {
      offerUndo({
        message: suspended ? t('تم وقف حساب المدرب') : t('تم رجوع حساب المدرب للعمل'),
        onUndo: async () => {
          await setAccountStatus(coachId, !suspended);
          await queryClient.invalidateQueries({ queryKey: ['coach', coachId] });
          await queryClient.invalidateQueries({ queryKey: ['coaches'] });
          await queryClient.invalidateQueries({ queryKey: ['accounts'] });
        },
      });
      void queryClient.invalidateQueries({ queryKey: ['coach', coachId] });
      void queryClient.invalidateQueries({ queryKey: ['coaches'] });
      void queryClient.invalidateQueries({ queryKey: ['accounts'] });
    },
  });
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
        <ScreenHeader eyebrow={t('المدربين')} title={t('المدرب')} subtitle={t('ملف المدرب.')} />
        <EmptyState
          icon="alert"
          title={detail.error ? t('تعذّرت قراءة المدرب') : t('لا يوجد مدرب بالرقم ده')}
          body={
            detail.error
              ? String(detail.error)
              : t('لا يوجد صف بالرقم ده في جدول المدربين، أو الحساب التي فاتح غير مسموح له يقراه.')
          }
          action={
            <Link to="/coaches">
              <Button variant="secondary">{t('رجوع للمدربين')}</Button>
            </Link>
          }
        />
      </div>
    );
  }

  const { coach, plans, clients, earnings, activeSubscriptions, lastSeenAvailable } = detail.data;
  const activityColumn = lastSeenAvailable ? t('آخر نشاط') : t('آخر نشاط (من غير فتح التطبيق)');

  return (
    <div className="space-y-6">
      <div>
        <Link to="/coaches" className="text-[12px] text-fg-dim hover:text-fg">
          {' '}{t('← المدربين')}{' '}</Link>
        <ScreenHeader
          eyebrow={t('مدرب')}
          title={coach.name ?? t('مدرب من غير اسم')}
          avatar={<Avatar name={coach.name ?? '?'} src={coach.avatarUrl} size={64} />}
          subtitle={coach.headline ?? t('لا يوجد وصف على الملف.')}
          actions={
            <div className="flex items-center gap-2">
              {coach.accountStatus === 'suspended' ? <Badge tone="red">{t('الحساب موقوف')}</Badge> : null}
              <Badge tone={coach.isListed ? 'green' : 'neutral'}>{coach.isListed ? t('ظاهر في الدليل') : t('غير ظاهر')}</Badge>
              <Button
                variant={coach.accountStatus === 'suspended' ? 'primary' : 'secondary'}
                disabled={suspension.isPending}
                onClick={() => setConfirming(coach.accountStatus !== 'suspended')}
              >
                {coach.accountStatus === 'suspended' ? t('رجّع الحساب') : t('وقف الحساب')}
              </Button>
            </div>
          }
        />
      </div>

      <div className="grid gap-3 sm:grid-cols-2 lg:grid-cols-4">
        <StatCard label={t('عملاء')} value={clients.length} hint={t('الناس التي ليهم اشتراك معاه')} />
        <StatCard label={t('اشتراكات نشطة')} value={activeSubscriptions} hint={t('اشتراك حالته نشط')} />
        <StatCard
          label={t('إجمالي المدفوعات')}
          value={earnings === null ? t('غير متاح') : formatCents(earnings.grossCents, earnings.currency)}
          tone={earnings === null ? 'muted' : 'default'}
          hint={earnings === null ? t('قراءة الإيرادات غير مسموحة للحساب ده') : tt`${earnings.paymentCount} دفعة مسجّلة`}
        />
        {coach.reviewsCount > 0 ? (
          <StatCard label={t('التقييم')} value={`${coach.rating} / 5`} hint={tt`${coach.reviewsCount} تقييم`} />
        ) : (
          // No reviews means no rating: a number nobody gave is not shown.
          <StatCard label={t('التقييم')} value="—" hint={t('مفيش تقييمات بعد')} />
        )}
      </div>

      <div className="grid gap-4 lg:grid-cols-[1fr_1fr]">
        <Card>
          <CardHeader label={t('بيانات المدرب')} />
          <DetailSections>
            <DetailSection label={t('الملف')}>
              <DetailRow label={t('المدينة')}>{coach.city ?? <DetailMissing>{t('غير مذكورة')}</DetailMissing>}</DetailRow>
              <DetailRow label={t('التخصص')}>{coach.specialty ?? <DetailMissing>{t('غير مذكور')}</DetailMissing>}</DetailRow>
              <DetailRow label={t('سنين الخبرة')}>
                {coach.yearsExperience === null ? <DetailMissing>{t('غير مذكورة')}</DetailMissing> : tt`${coach.yearsExperience} سنة`}
              </DetailRow>
              <DetailRow label={t('قدّم')}>
                {coach.appliedAt ? formatDay(coach.appliedAt) : <DetailMissing>{t('لا يوجد تاريخ')}</DetailMissing>}
              </DetailRow>
            </DetailSection>
            <DetailSection label={t('نبذة')}>
              <DetailRow label={t('الوصف')}>
                {coach.bio ? (
                  <span className="block border-s-2 border-red/50 ps-3 leading-relaxed">{coach.bio}</span>
                ) : (
                  <DetailMissing>{t('لا يوجد وصف مكتوب.')}</DetailMissing>
                )}
              </DetailRow>
            </DetailSection>
          </DetailSections>
        </Card>

        <Card>
          <CardHeader
            label={t('خططه')}
            action={
              <span className="num text-[11px] text-fg-dim">
                {counted(plans.length, 'plan')}
              </span>
            }
          />
          <div className="px-5 pb-5 pt-3">
            {plans.length === 0 ? (
              <p className="rounded-inner border border-hairline px-4 py-6 text-center text-[12.5px] text-fg-dim">
                {' '}{t('لا توجد خطط على هذا المدرب. أي لا يوجد اشتراك يمكن إبرامه معه.')}{' '}</p>
            ) : (
              <div className="table-frame">
                <table className="data-table">
                  <thead>
                    <tr>
                      <th>{t('الخطة')}</th>
                      <th>{t('القيمة')}</th>
                      <th>{t('المدة')}</th>
                      <th>{t('الحالة')}</th>
                    </tr>
                  </thead>
                  <tbody>
                    {plans.map((plan) => (
                      <tr key={plan.id}>
                        <td className="font-medium text-fg">{plan.name}</td>
                        <td className="num whitespace-nowrap text-fg-secondary">{formatCents(plan.priceCents, plan.currency)}</td>
                        <td className="whitespace-nowrap text-fg-secondary">
                          {plan.intervalMonths === 1 ? t('كل شهر') : tt`كل ${plan.intervalMonths} شهور`}
                        </td>
                        <td>
                          <Badge tone={plan.isActive ? 'green' : 'neutral'}>{plan.isActive ? t('متاحة') : t('مقفولة')}</Badge>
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
        <CardHeader label={t('عملاؤه')} action={<span className="num text-[11px] text-fg-dim">{counted(clients.length, 'client')}</span>} />
        <div className="px-5 pb-5 pt-3">
          {clients.length === 0 ? (
            <p className="rounded-inner border border-hairline px-4 py-6 text-center text-[12.5px] text-fg-dim">
              {' '}{t('لا يوجد عميل تحت المدرب ده لحد الآن.')}{' '}</p>
          ) : (
            <div className="table-frame">
              <table className="data-table">
                <thead>
                  <tr>
                    <th>{t('العميل')}</th>
                    <th>{t('الخطة')}</th>
                    <th>{t('الحالة')}</th>
                    <th>{t('الفترة')}</th>
                    <th>{activityColumn}</th>
                  </tr>
                </thead>
                <tbody>
                  {clients.map((client) => (
                    <tr key={client.id}>
                      <td>
                        <Link to={`/clients/${client.id}`} className="font-medium text-fg hover:text-red">
                          {client.name ?? t('من غير اسم')}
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
                          tt`فتح التطبيق ${relativeDay(client.lastSeenAt)}`
                        ) : client.activity ? (
                          <span title={formatTimestamp(client.activity.at)}>
                            {activityLabel(client.activity)} · {relativeDay(client.activity.at)}
                          </span>
                        ) : (
                          t('لا يوجد نشاط مسجّل')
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
      <ConfirmDialog
        open={confirming}
        title={coach.accountStatus === 'suspended' ? t('ترجّع حساب المدرب؟') : t('توقف حساب المدرب؟')}
        body={
          coach.accountStatus === 'suspended'
            ? t('الحساب يرجع نشط، وخططه تفضل زي ما هي، ويقدر يدخل تاني.')
            : t('الإيقاف بيمنع دخوله التطبيق وكل نداء منه، وعملاؤه بيفضلوا على اشتراكاتهم زي ما هي.')
        }
        facts={[
          { label: t('المدرب'), value: coach.name ?? t('مدرب من غير اسم') },
          { label: t('العملاء'), value: String(coach.clientsCount) },
        ]}
        warning={coach.accountStatus === 'suspended' ? null : t('ده بيقفل شغله مع عملائه: مش هيقدر يرد على شات ولا ينشر خطة.')}
        confirmLabel={coach.accountStatus === 'suspended' ? t('أيوه، رجّعه') : t('أيوه، وقفه')}
        busy={suspension.isPending}
        onConfirm={() => {
          setConfirming(false);
          suspension.mutate(coach.accountStatus !== 'suspended');
        }}
        onClose={() => setConfirming(false)}
      />

    </div>
  );
}
