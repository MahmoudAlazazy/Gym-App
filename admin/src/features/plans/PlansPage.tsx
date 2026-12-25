import { useState } from 'react';
import { keepPreviousData, useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { PLANS_PAGE_SIZE, listPlans, reviewPlan, type PlanReviewStatus, type PlanRow } from '../../data/plans';
import { formatCents } from '../../domain/money';
import { formatDay } from '../../lib/format';
import { Badge } from '../../ui/Badge';
import { Button } from '../../ui/Button';
import { EmptyState } from '../../ui/EmptyState';
import { Input } from '../../ui/Field';
import { DetailItems, DetailMissing, DetailRow, DetailSection, DetailSections } from '../../ui/Detail';
import { ActionBar, DetailEmpty, IdentityBand, MasterDetail, QueueRow } from '../../ui/MasterDetail';
import { Notice } from '../../ui/Notice';
import { Pagination } from '../../ui/Pagination';
import { ScreenHeader } from '../../ui/ScreenHeader';
import { Skeleton } from '../../ui/Skeleton';
import { ConfirmDialog } from '../../ui/ConfirmDialog';
import { t, tt } from '../../lib/copy';
import { initials } from '../applications/ApplicationsPage';
import { PlanFormDialog } from './PlanFormDialog';

const FILTERS: { value: PlanReviewStatus | ''; label: string }[] = [
  { value: 'pending', get label() { return t('تحت المراجعة'); } },
  { value: 'approved', get label() { return t('معروضة للبيع'); } },
  { value: 'rejected', get label() { return t('مرفوضة'); } },
  { value: '', get label() { return t('الكل'); } },
];

const STATUS_TONE = { pending: 'gold', approved: 'green', rejected: 'red' } as const;
const STATUS_LABEL = {
  pending: () => t('تحت المراجعة'),
  approved: () => t('معروضة'),
  rejected: () => t('مرفوضة'),
} as const;

/** "every month", "every 3 months": how the tier's length reads in a row. */
function intervalLabel(months: number): string {
  if (months === 1) return t('كل شهر');
  if (months === 12) return t('كل سنة');
  return tt`كل ${months} شهور`;
}

/**
 * The plans a client can buy: the club's own, the ones made for one coach, and
 * the coach's own waiting for a decision.
 *
 * A coach's plan is written `pending` and stays off sale until it is approved
 * here, so this screen is the difference between a coach who can sell and one who
 * cannot. A plan the club writes is on sale at once: it is written above, in the
 * same screen, and it is the admin's own price list.
 */
export default function PlansPage() {
  const [status, setStatus] = useState<PlanReviewStatus | ''>('pending');
  const [page, setPage] = useState(0);
  const [selectedId, setSelectedId] = useState<string | null>(null);
  const [creating, setCreating] = useState(false);
  const queryClient = useQueryClient();

  const plans = useQuery({
    queryKey: ['plans', status, page],
    queryFn: () => listPlans({ status: status === '' ? null : status, page }),
    placeholderData: keepPreviousData,
  });

  const review = useMutation({
    mutationFn: (input: { planId: string; approve: boolean; note: string | null }) => reviewPlan(input),
    onSuccess: async () => {
      setSelectedId(null);
      await queryClient.invalidateQueries({ queryKey: ['plans'] });
      await queryClient.invalidateQueries({ queryKey: ['coaches'] });
      await queryClient.invalidateQueries({ queryKey: ['overview'] });
    },
  });

  const rows = plans.data?.rows ?? [];
  const total = plans.data?.total ?? 0;
  const totalAll = plans.data?.totalAll ?? 0;
  const selected = rows.find((row) => row.id === selectedId) ?? null;

  function onListKeyDown(event: React.KeyboardEvent<HTMLDivElement>) {
    if (!['ArrowDown', 'ArrowUp', 'Home', 'End'].includes(event.key) || rows.length === 0) return;
    event.preventDefault();
    const index = rows.findIndex((row) => row.id === selectedId);
    let next = index;
    if (event.key === 'ArrowDown') next = index < 0 ? 0 : Math.min(index + 1, rows.length - 1);
    if (event.key === 'ArrowUp') next = index < 0 ? 0 : Math.max(index - 1, 0);
    if (event.key === 'Home') next = 0;
    if (event.key === 'End') next = rows.length - 1;
    if (rows[next]) setSelectedId(rows[next].id);
  }

  const list = (
    <>
      <div className="flex flex-nowrap gap-1 overflow-x-auto border-b border-hairline px-3 py-2.5">
        {FILTERS.map((filter) => (
          <button
            key={filter.label}
            type="button"
            onClick={() => {
              setStatus(filter.value);
              setPage(0);
              setSelectedId(null);
            }}
            aria-pressed={status === filter.value}
            className="chip"
          >
            {filter.label}
          </button>
        ))}
      </div>

      {plans.isPending ? (
        <div className="space-y-1.5 p-2">
          {Array.from({ length: 6 }, (_, index) => (
            <Skeleton key={index} className="h-[68px] w-full rounded-inner" />
          ))}
        </div>
      ) : rows.length === 0 ? (
        <div className="flex flex-1 items-center justify-center p-6 text-center">
          <div>
            <p className="text-sm font-semibold text-fg-secondary">
              {status === 'pending' ? t('لا شيء بانتظار المراجعة') : t('لا توجد باقة في الفلتر ده')}
            </p>
            <p className="mt-1.5 text-[11px] leading-relaxed text-fg-dim">
              {totalAll === 0
                ? t('مفيش أي باقة اتعملت لحد الآن. اكتب أول باقة من فوق، أو استنى باقة من مدرب.')
                : tt`${totalAll} باقة في الإجمالي، ولا واحدة في الفلتر ده.`}
            </p>
          </div>
        </div>
      ) : (
        <>
          <div
            role="listbox"
            aria-label={t('باقات المدربين')}
            tabIndex={0}
            onKeyDown={onListKeyDown}
            className="stagger flex-1 overflow-y-auto p-2 focus-visible:outline-offset-[-2px]"
          >
            {rows.map((plan) => (
              <QueueRow
                key={plan.id}
                selected={plan.id === selectedId}
                onSelect={() => setSelectedId(plan.id)}
                title={plan.nameAr ?? plan.name}
                subtitle={plan.coachName ?? t('كل المدربين')}
                status={<Badge tone={STATUS_TONE[plan.reviewStatus]}>{STATUS_LABEL[plan.reviewStatus]()}</Badge>}
                meta={
                  <>
                    <span className="num">{formatCents(plan.priceCents, plan.currency)}</span>
                    <span aria-hidden className="text-fg-dim/50">
                      /
                    </span>
                    <span>{intervalLabel(plan.intervalMonths)}</span>
                  </>
                }
              />
            ))}
          </div>
          <div className="border-t border-hairline px-3 py-2">
            <Pagination
              page={page}
              pageSize={PLANS_PAGE_SIZE}
              total={total}
              onPage={(next) => {
                setPage(next);
                setSelectedId(null);
              }}
              kind="plan"
            />
          </div>
        </>
      )}
    </>
  );

  const detail = selected ? (
    <PlanDetail
      key={selected.id}
      plan={selected}
      busy={review.isPending && review.variables?.planId === selected.id}
      result={review.isSuccess && review.variables?.planId === selected.id ? review.data : null}
      onReview={(approve, note) => review.mutate({ planId: selected.id, approve, note })}
    />
  ) : (
    <DetailEmpty
      title={t('لم يتم اختيار شيء')}
      body={t('اختر باقة من القايمة تشوف سعرها وتفاصيلها وتقرر تعرضها للبيع ولا لأ. الأسهم بتنقّل في الطابور.')}
    />
  );

  return (
    <div className="space-y-6">
      <ScreenHeader
        eyebrow={t('باقات المدربين')}
        title={t('باقات المدربين')}
        subtitle={t('الباقة اللي بيكتبها المدرب مبتظهرش للعملاء ومبتتباعش غير بعد الموافقة هنا. الباقة اللي بتكتبها انت بتتعرض على طول.')}
        actions={
          <Button onClick={() => setCreating(true)}>{t('باقة جديدة')}</Button>
        }
      />

      {review.isError ? (
        <Notice tone="error" title={t('المراجعة ما تمتش')}>
          {review.error.message}
        </Notice>
      ) : null}

      {plans.isError ? (
        <EmptyState
          icon="alert"
          title={t('تعذّرت قراءة الباقات')}
          body={plans.error.message}
          action={
            <Button variant="secondary" onClick={() => void plans.refetch()}>
              {' '}{t('أعد المحاولة')}{' '}</Button>
          }
        />
      ) : (
        <MasterDetail list={list} detail={detail} />
      )}

      <PlanFormDialog open={creating} onClose={() => setCreating(false)} />
    </div>
  );
}

function PlanDetail(props: {
  plan: PlanRow;
  busy: boolean;
  result: PlanReviewStatus | null;
  onReview: (approve: boolean, note: string | null) => void;
}) {
  const { plan } = props;
  const [pending, setPending] = useState<'approve' | 'reject' | null>(null);
  const [note, setNote] = useState('');
  const open = plan.reviewStatus === 'pending';

  return (
    <div className="pane-enter flex min-h-0 flex-1 flex-col">
      <IdentityBand
        initials={initials(plan.coachName ?? plan.nameAr ?? plan.name)}
        name={plan.nameAr ?? plan.name}
        status={<Badge tone={STATUS_TONE[plan.reviewStatus]}>{STATUS_LABEL[plan.reviewStatus]()}</Badge>}
        line={
          <>
            {plan.coachName ?? t('كل المدربين')}
            {plan.updatedAt ? <span className="text-fg-dim">{` / ${formatDay(plan.updatedAt)}`}</span> : null}
          </>
        }
      />

      <div className="min-h-0 flex-1 overflow-y-auto">
        <DetailSections>
          <DetailSection label={t('الباقة')}>
            <DetailRow label={t('الاسم')}>{plan.nameAr ?? <DetailMissing>{t('غير مذكور')}</DetailMissing>}</DetailRow>
            <DetailRow label={t('الاسم بالإنجليزي')}>{plan.name}</DetailRow>
            <DetailRow label={t('السعر')} mono>
              {formatCents(plan.priceCents, plan.currency)}
            </DetailRow>
            <DetailRow label={t('المدة')}>{intervalLabel(plan.intervalMonths)}</DetailRow>
            <DetailRow label={t('جلسات في الشهر')} mono>
              {plan.sessionsPerMonth === null ? <DetailMissing>{t('غير محدد')}</DetailMissing> : plan.sessionsPerMonth}
            </DetailRow>
          </DetailSection>

          <DetailSection label={t('اللي بياخده العميل')}>
            <DetailRow label={t('المميزات')}>
              <DetailItems items={plan.featuresAr.length ? plan.featuresAr : plan.features} empty="none" />
            </DetailRow>
          </DetailSection>

          <DetailSection label={plan.coachId === null ? t('الجهة') : t('المدرب')}>
            <DetailRow label={plan.coachId === null ? t('بتتعرض لـ') : t('الاسم')}>
              {plan.coachName ?? t('كل المدربين')}
            </DetailRow>
            {/* A plan for every coach has no one coach's address to print. */}
            {plan.coachId === null ? null : (
              <DetailRow label={t('البريد الإلكتروني')}>
                {plan.coachEmail ?? <DetailMissing>{t('غير مذكور')}</DetailMissing>}
              </DetailRow>
            )}
          </DetailSection>

          {plan.reviewNote ? (
            <DetailSection label={t('ملاحظة المراجعة')}>
              <DetailRow label={t('مكتوبة')}>
                <span className="block border-s-2 border-red/50 ps-3 leading-relaxed">{plan.reviewNote}</span>
              </DetailRow>
            </DetailSection>
          ) : null}
        </DetailSections>
      </div>

      <ActionBar>
        {open ? (
          <>
            <div className="flex flex-wrap items-center gap-2">
              <div className="min-w-48 flex-1">
                <Input
                  value={note}
                  onChange={(event) => setNote(event.target.value)}
                  placeholder={t('سبب الرفض أو ملاحظة (اختياري)')}
                  aria-label={t('ملاحظة المراجعة')}
                />
              </div>
              <Button
                size="sm"
                loading={props.busy}
                onClick={() => setPending('approve')}
              >
                {' '}{t('اعرضها للبيع')}{' '}</Button>
              <Button
                size="sm"
                variant="secondary"
                disabled={props.busy}
                onClick={() => setPending('reject')}
              >
                {' '}{t('ارفض')}{' '}</Button>
            </div>
            {props.result ? (
              <p className="mt-3 text-[13px] text-green">
                {props.result === 'approved'
                  ? t('تمت الموافقة. الباقة بقت معروضة والعميل يقدر يشترك فيها.')
                  : t('تم الرفض. الباقة فضلت مقفولة والسبب بيوصل للمدرب.')}
              </p>
            ) : null}
          </>
        ) : (
          <div>
            <p className="text-[13px] text-fg-secondary">
              {plan.reviewStatus === 'rejected' ? t('مرفوضة') : t('معروضة للبيع')}
              {plan.reviewedByName && plan.origin === 'coach' ? ` / ${plan.reviewedByName}` : ''}
            </p>
            {/* The club wrote this one, so there was no decision to note. */}
            {plan.origin === 'admin' ? null : plan.reviewNote ? (
              <p className="mt-1 text-[12px] leading-relaxed text-fg-dim">{t('ملاحظة:')}{' '}{plan.reviewNote}</p>
            ) : (
              <p className="mt-1 text-[11px] text-fg-dim">{t('لا يوجد ملاحظة على القرار.')}</p>
            )}
          </div>
        )}
      </ActionBar>

      <ConfirmDialog
        open={pending !== null}
        title={pending === 'approve' ? t('اعرض الباقة للبيع؟') : t('رفض الباقة؟')}
        body={
          pending === 'approve'
            ? t('الموافقة بتعرض الباقة على العملاء في تطبيقهم، وبعدها العميل يقدر يشترك ويدفع فيها.')
            : t('الرفض بيسيب الباقة مقفولة ومش بتظهر للعملاء، والسبب اللي كتبته بيرجع للمدرب.')
        }
        facts={[
          { label: t('الباقة'), value: plan.nameAr ?? plan.name },
          { label: t('السعر'), value: formatCents(plan.priceCents, plan.currency) },
          { label: t('المدة'), value: intervalLabel(plan.intervalMonths) },
          { label: t('لمين؟'), value: plan.coachName ?? t('كل المدربين') },
        ]}
        confirmLabel={pending === 'approve' ? t('أيوه، اعرضها') : t('أيوه، ارفض')}
        busy={props.busy}
        onConfirm={() => {
          const decision = pending;
          setPending(null);
          if (decision) props.onReview(decision === 'approve', note.trim() === '' ? null : note.trim());
        }}
        onClose={() => setPending(null)}
      />
    </div>
  );
}
