import { useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { Link, useParams } from 'react-router-dom';
import { clientDetail } from '../../data/clientDetail';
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
import { t, tt } from '../../lib/copy';
import { counted } from '../../lib/arabic';

const GOAL_LABELS: Record<string, string> = {
  get lose_weight() {
    return t('خسارة وزن');
  },
  get lose_fat() {
    return t('خسارة وزن');
  },
  get build_muscle() {
    return t('بناء عضل');
  },
  get get_in_shape() {
    return t('شد الجسم');
  },
  get recomp() {
    return t('شد الجسم');
  },
  get general_fitness() {
    return t('لياقة عامة');
  },
  get maintain() {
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
 * One client, as the admin needs to see him: who he is, whether the account is
 * in good standing, what he pays for, who coaches him, what he trains, what he
 * has actually done, and the two things an admin ever changes about him.
 *
 * The order is deliberate. Identity and standing first, because that is the
 * question that brings anyone here. Then the money, because a subscription
 * problem is the second. Then the work: program, progress, form checks, history.
 * The actions sit in the header next to the status they change, not at the
 * bottom of the page where an admin has to hunt for them.
 */
export default function ClientDetailPage() {
  const { clientId = '' } = useParams();
  // Before any early return: a hook after one changes the hook list between renders.
  const [confirming, setConfirming] = useState(false);
  const queryClient = useQueryClient();
  const detail = useQuery({ queryKey: ['client', clientId], queryFn: () => clientDetail(clientId), enabled: clientId !== '' });
  // Suspending is the API's decision: it refuses the account on sign-in and on
  // every authenticated call, so the button only asks.
  const suspension = useMutation({
    mutationFn: (suspended: boolean) => setAccountStatus(clientId, suspended),
    onSuccess: (_data, suspended) => {
      offerUndo({
        message: suspended ? t('تم وقف الحساب') : t('تم رجوع الحساب للعمل'),
        onUndo: async () => {
          await setAccountStatus(clientId, !suspended);
          await queryClient.invalidateQueries({ queryKey: ['client', clientId] });
          await queryClient.invalidateQueries({ queryKey: ['clients'] });
          await queryClient.invalidateQueries({ queryKey: ['accounts'] });
        },
      });
      void queryClient.invalidateQueries({ queryKey: ['client', clientId] });
      void queryClient.invalidateQueries({ queryKey: ['clients'] });
      void queryClient.invalidateQueries({ queryKey: ['accounts'] });
    },
  });

  if (detail.isPending) {
    return (
      <div className="space-y-4">
        <Skeleton className="h-8 w-48" />
        <Skeleton className="h-32 w-full rounded-card" />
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

  const { client, subscription, payments, goal, program, progress, formChecks, money, lastSeenAvailable } = detail.data;
  const suspended = client.status === 'suspended';
  const lastActivity = client.lastSeenAt ?? client.activity?.at ?? null;

  return (
    <div className="space-y-5">
      <Link to="/clients" className="text-[12px] text-fg-dim hover:text-fg">
        {' '}{t('← العملاء')}{' '}
      </Link>

      {/* Identity and standing: the reason anyone opens this page. */}
      <Card className="relative overflow-hidden px-6 py-6">
        <div className="pointer-events-none absolute inset-x-0 top-0 h-px bg-gradient-to-l from-transparent via-red/60 to-transparent" />
        <div className="flex flex-wrap items-start justify-between gap-5">
          <div className="flex items-center gap-4">
            <Avatar name={client.name ?? '?'} src={client.avatarUrl} size={72} />
            <div>
              <div className="flex flex-wrap items-center gap-2">
                <h1 className="text-2xl font-extrabold tracking-tight text-fg">{client.name ?? t('بدون اسم')}</h1>
                <Badge tone={suspended ? 'red' : 'green'}>{suspended ? t('موقوف') : t('نشط')}</Badge>
                {subscription ? (
                  <Badge tone={SUBSCRIPTION_STATUS_TONE[subscription.status]}>
                    {subscription.status === 'active' ? t('مشترك') : SUBSCRIPTION_STATUS_LABELS[subscription.status]}
                  </Badge>
                ) : (
                  <Badge tone="neutral">{t('بدون اشتراك')}</Badge>
                )}
              </div>
              <p className="mt-1.5 flex flex-wrap items-center gap-x-3 gap-y-1 text-[12.5px] text-fg-secondary">
                {client.phone ? (
                  <span dir="ltr" className="num">
                    {client.phone}
                  </span>
                ) : (
                  <span className="text-fg-dim">{t('لا يوجد رقم على الحساب')}</span>
                )}
                <span className="before:text-fg-dim before:content-['·']">
                  {t('انضم')} {formatDay(client.joinedAt)}
                </span>
                <span className="before:text-fg-dim before:content-['·']">
                  {t('آخر نشاط')} {lastActivity ? relativeDay(lastActivity) : t('لا يوجد نشاط مسجّل')}
                </span>
              </p>
              <p className="mt-2 text-[12.5px] text-fg-secondary">
                {subscription ? (
                  <>
                    {t('مع')}{' '}
                    <Link to={`/coaches/${subscription.coachId}`} className="text-fg hover:text-red">
                      {subscription.coachName ?? t('مدرب من غير اسم')}
                    </Link>
                    {' · '}
                    {subscription.planName ?? t('خطة من غير اسم')}
                  </>
                ) : (
                  t('لا يوجد مدرب مرتبط بالعميل ده.')
                )}
              </p>
            </div>
          </div>

          {/* The actions that change him, next to the status they change. */}
          <div className="flex items-center gap-2">
            {subscription ? (
              <Link to={`/coaches/${subscription.coachId}`}>
                <Button variant="secondary">{t('ملف المدرب')}</Button>
              </Link>
            ) : null}
            <Button
              variant={suspended ? 'primary' : 'secondary'}
              disabled={suspension.isPending}
              onClick={() => setConfirming(!suspended)}
            >
              {suspended ? t('رجّع الحساب') : t('وقف الحساب')}
            </Button>
          </div>
        </div>

        {/* Four figures that answer the rest in one line. */}
        <div className="mt-6 grid grid-cols-2 gap-3 lg:grid-cols-4">
          <Figure
            label={t('إجمالي المدفوع')}
            value={money ? formatCents(money.paidCents, subscription?.currency ?? 'EGP') : '—'}
            hint={money ? tt`${money.paidCount} دفعة مكتملة` : t('لا يوجد دفعات')}
          />
          <Figure
            label={t('الاشتراك')}
            value={subscription ? periodLabel(subscription.periodEnd) : '—'}
            hint={
              subscription && subscription.priceCents !== null
                ? formatCents(subscription.priceCents, subscription.currency)
                : t('لا يوجد اشتراك')
            }
          />
          <Figure
            label={t('البرنامج')}
            value={program ? program.title : '—'}
            hint={program ? tt`${program.weeks} أسبوع · ${program.active ? t('شغّال') : t('متوقف')}` : t('لا يوجد برنامج')}
          />
          <Figure
            label={t('التمرين')}
            value={progress ? tt`${progress.sessions} جلسة` : '—'}
            hint={progress?.lastSessionAt ? tt`آخر جلسة ${relativeDay(progress.lastSessionAt)}` : t('لا يوجد تسجيل')}
          />
        </div>
      </Card>

      <div className="grid gap-4 lg:grid-cols-[1.15fr_1fr]">
        {/* The money: what he is on, what he has paid. */}
        <Card>
          <CardHeader
            label={t('الاشتراك والمدفوعات')}
            action={
              <span className="num text-[11px] text-fg-dim">
                {counted(payments.length, 'payment')}
              </span>
            }
          />
          {subscription ? (
            <DetailSections>
              <DetailSection label={t('الاشتراك الحالي')}>
                <DetailRow label={t('المدرب')}>
                  <Link to={`/coaches/${subscription.coachId}`} className="text-fg hover:text-red">
                    {subscription.coachName ?? t('مدرب من غير اسم')}
                  </Link>
                </DetailRow>
                <DetailRow label={t('الخطة')}>{subscription.planName ?? <DetailMissing>{t('الخطة غير موجودة')}</DetailMissing>}</DetailRow>
                <DetailRow label={t('القيمة')} mono>
                  {subscription.priceCents === null ? (
                    <DetailMissing>{t('لا يوجد سعر')}</DetailMissing>
                  ) : (
                    formatCents(subscription.priceCents, subscription.currency)
                  )}
                </DetailRow>
                <DetailRow label={t('بدأ')}>
                  {subscription.startedAt ? formatDay(subscription.startedAt) : <DetailMissing>{t('لم يبدأ')}</DetailMissing>}
                </DetailRow>
                <DetailRow label={t('الفترة')}>{periodLabel(subscription.periodEnd)}</DetailRow>
              </DetailSection>
            </DetailSections>
          ) : (
            <div className="px-5 py-5">
              <p className="text-[13px] leading-relaxed text-fg-secondary">
                {' '}
                {t('هذا العميل غير مشترك مع أي مدرب. لا خطة ولا مدفوعات، وهذا ليس خطأ في الشاشة: لا يوجد صف اشتراك في قاعدة البيانات.')}{' '}
              </p>
            </div>
          )}
          <div className="px-5 pb-5 pt-2">
            {payments.length === 0 ? (
              <p className="rounded-inner border border-hairline px-4 py-6 text-center text-[12.5px] text-fg-dim">
                {' '}
                {t('لا يوجد دفعات مسجّلة على العميل ده.')}{' '}
              </p>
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

        {/* The work: his answers, his measurements, what he has logged. */}
        <div className="space-y-4">
          <Card>
            <CardHeader label={t('الهدف والقياسات')} />
            <DetailSections>
              <DetailSection label={t('الاستبيان')}>
                <DetailRow label={t('الهدف')}>
                  {goal ? GOAL_LABELS[goal.goal] ?? goal.goal : <DetailMissing>{t('لم يجب على الاستبيان')}</DetailMissing>}
                </DetailRow>
                <DetailRow label={t('المستوى')}>
                  {goal?.experience ? EXPERIENCE_LABELS[goal.experience] ?? goal.experience : <DetailMissing>{t('غير محدد')}</DetailMissing>}
                </DetailRow>
                <DetailRow label={t('أيام الأسبوع')}>
                  {goal?.daysPerWeek == null ? <DetailMissing>{t('غير محدد')}</DetailMissing> : tt`${goal.daysPerWeek} أيام`}
                </DetailRow>
              </DetailSection>
              <DetailSection label={t('القياسات')}>
                <DetailRow label={t('الوزن')}>
                  {goal?.weightKg == null ? <DetailMissing>{t('غير مسجّل')}</DetailMissing> : tt`${goal.weightKg} كجم`}
                </DetailRow>
                <DetailRow label={t('الطول')}>
                  {goal?.heightCm == null ? <DetailMissing>{t('غير مسجّل')}</DetailMissing> : tt`${goal.heightCm} سم`}
                </DetailRow>
                <DetailRow label={t('السن')}>{goal?.age == null ? <DetailMissing>{t('غير مسجّل')}</DetailMissing> : tt`${goal.age}`}</DetailRow>
              </DetailSection>
            </DetailSections>
          </Card>

          <Card>
            <CardHeader label={t('النشاط والمراجعة')} />
            <DetailSections>
              <DetailSection label={t('التمرين')}>
                <DetailRow label={t('البرنامج')}>
                  {program ? program.title : <DetailMissing>{t('لا يوجد برنامج مسند')}</DetailMissing>}
                </DetailRow>
                <DetailRow label={t('الجلسات')}>
                  {progress ? tt`${progress.sessions} جلسة · ${progress.sets} سِت` : <DetailMissing>{t('لا يوجد تسجيل')}</DetailMissing>}
                </DetailRow>
                <DetailRow label={t('الحجم')} mono>
                  {progress ? tt`${Math.round(progress.volumeKg)} كجم` : <DetailMissing>—</DetailMissing>}
                </DetailRow>
              </DetailSection>
              <DetailSection label={t('فحوصات الأداء')}>
                <DetailRow label={t('مُرسلة')}>{formChecks ? tt`${formChecks.total}` : <DetailMissing>0</DetailMissing>}</DetailRow>
                <DetailRow label={t('شاهدها المدرب')}>{formChecks ? tt`${formChecks.watched}` : <DetailMissing>0</DetailMissing>}</DetailRow>
                <DetailRow label={t('آخر واحد')}>
                  {formChecks?.latestAt ? relativeDay(formChecks.latestAt) : <DetailMissing>{t('لا يوجد')}</DetailMissing>}
                </DetailRow>
              </DetailSection>
              <DetailSection label={t('آخر نشاط')}>
                <DetailRow label={t('آخر حركة')}>
                  {client.activity ? (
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
                      {' '}
                      {t('السجل ده مبني على التي أُنشئ في قاعدة البيانات (تمرين، صورة أكل، فيديو، رسالة).')}{' '}
                    </span>
                  </DetailRow>
                ) : null}
              </DetailSection>
            </DetailSections>
          </Card>
        </div>
      </div>

      <ConfirmDialog
        open={confirming}
        title={suspended ? t('ترجّع حساب العميل؟') : t('توقف حساب العميل؟')}
        body={
          suspended
            ? t('الحساب يرجع نشط، ويقدر يدخل التطبيق تاني من أول دخول بعده.')
            : t('الإيقاف مش ملصق على الصف: كل نداء من التطبيق بيترفض، والدخول الجاي ممنوع لحد ما يترجع.')
        }
        facts={[
          { label: t('العميل'), value: client.name ?? t('بلا اسم') },
          { label: t('الاشتراك'), value: subscription?.planName ?? t('لا يوجد اشتراك') },
        ]}
        warning={suspended ? null : t('المدرب بيشوف العميل موقوف في قائمته، والعميل مش هيقدر يستخدم التطبيق.')}
        confirmLabel={suspended ? t('أيوه، رجّعه') : t('أيوه، وقفه')}
        busy={suspension.isPending}
        onConfirm={() => {
          setConfirming(false);
          suspension.mutate(!suspended);
        }}
        onClose={() => setConfirming(false)}
      />
    </div>
  );
}

/** One figure inside the header band: label, value, and the line under it. */
function Figure({ label, value, hint }: { label: string; value: string; hint: string }) {
  return (
    <div className="rounded-inner border border-hairline bg-surface/40 px-4 py-3">
      <p className="label text-fg-dim">{label}</p>
      <p className="mt-1.5 truncate text-[15px] font-bold text-fg" title={value}>
        {value}
      </p>
      <p className="mt-0.5 truncate text-[11px] text-fg-dim" title={hint}>
        {hint}
      </p>
    </div>
  );
}
