import { useState } from 'react';
import { keepPreviousData, useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useIdentity } from '../../app/identity';
import { offerUndo } from '../../lib/undo';
import { RECEIPTS_BUCKET } from '../../data/receipts';
import { RECEIPTS_PAGE_SIZE, listReceipts, reviewReceipt } from '../../data/subscriptionReceipts';
import {
  DECISION_LABELS,
  tierLabel,
  type PendingReceipt,
  type ReceiptFilter,
  type ReviewDecision,
} from '../../domain/subscriptionReceipt';
import { formatCents } from '../../domain/money';
import { formatTimestamp } from '../../lib/format';
import { Badge } from '../../ui/Badge';
import { Button } from '../../ui/Button';
import { EmptyState } from '../../ui/EmptyState';
import { Input } from '../../ui/Field';
import { ActionBar, DetailEmpty, IdentityBand, MasterDetail, QueueRow } from '../../ui/MasterDetail';
import { DetailMissing, DetailRow, DetailSection, DetailSections } from '../../ui/Detail';
import { Notice } from '../../ui/Notice';
import { Pagination } from '../../ui/Pagination';
import { ScreenHeader } from '../../ui/ScreenHeader';
import { Skeleton } from '../../ui/Skeleton';
import { ConfirmDialog } from '../../ui/ConfirmDialog';
import { initials } from '../applications/ApplicationsPage';
import { ReceiptPreview } from '../receipts/ReceiptPreview';
import { t, tt } from '../../lib/copy';

const FILTERS: { value: ReceiptFilter; label: string }[] = [
  { value: 'pending', get label() { return t('تحت المراجعة'); } },
  { value: 'active', get label() { return t('مقبول'); } },
  { value: 'rejected', get label() { return t('مرفوض'); } },
  { value: null, get label() { return t('الكل'); } },
];

const STATUS_BADGE = {
  active: { tone: 'green', get label() { return t('مقبول'); } },
  rejected: { tone: 'red', get label() { return t('مرفوض'); } },
  pending: { tone: 'gold', get label() { return t('تحت المراجعة'); } },
} as const;

/** The client's name as far as the console can honestly read it. */
function clientLabel(row: PendingReceipt): string {
  if (row.clientNameState === 'ok') return row.clientName ?? t('عميل من غير اسم');
  if (row.clientNameState === 'no-name') return t('البروفايل من غير اسم');
  return t('الاسم غير مقروء');
}

export default function SubscriptionReceiptsPage() {
  const identity = useIdentity();
  const [status, setStatus] = useState<ReceiptFilter>('pending');
  const [page, setPage] = useState(0);
  const [selectedId, setSelectedId] = useState<string | null>(null);
  const queryClient = useQueryClient();

  const queue = useQuery({
    queryKey: ['receipt-queue', status, page],
    queryFn: () => listReceipts({ status, page }),
    placeholderData: keepPreviousData,
  });

  const review = useMutation({
    mutationFn: (input: { subscriptionId: string; decision: ReviewDecision; note: string | null }) =>
      reviewReceipt({ ...input, reviewerId: identity.userId }),
    onSuccess: async () => {
      offerUndo({
        message: t('قرار الإيصال'),
        onUndo: null,
        noUndoReason: t('الإجراء ده بيسجّل حركة على السيرفر ومفيش رجوع من الشاشة: التصحيح إجراء على السيرفر.'),
      });
      setSelectedId(null);
      await queryClient.invalidateQueries({ queryKey: ['receipt-queue'] });
      await queryClient.invalidateQueries({ queryKey: ['overview'] });
      await queryClient.invalidateQueries({ queryKey: ['money'] });
      await queryClient.invalidateQueries({ queryKey: ['clients'] });
    },
  });

  const rows = queue.data?.rows ?? [];
  const total = queue.data?.total ?? 0;
  const totalAll = queue.data?.totalAll ?? 0;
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

  const emptyTitle =
    status === 'pending'
      ? t('لا يوجد إيصال مستني')
      : status === 'active'
        ? t('لا يوجد إيصال مقبول بعد')
        : status === 'rejected'
          ? t('لا يوجد إيصال تم الرفض')
          : t('لا يوجد إيصال مرفوع بعد');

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

      {queue.isPending ? (
        <div className="space-y-1.5 p-2">
          {Array.from({ length: 5 }, (_, index) => (
            <Skeleton key={index} className="h-[76px] w-full rounded-inner" />
          ))}
        </div>
      ) : rows.length === 0 ? (
        <div className="flex flex-1 items-center justify-center p-6 text-center">
          <div>
            <p className="text-sm font-semibold text-fg-secondary">{emptyTitle}</p>
            <p className="mt-1.5 text-[11px] leading-relaxed text-fg-dim">
              {totalAll === 0
                ? t('لا يوجد شيء بهذه الصورة وصل إلى هذا الجدول. العميل الذي يدفع بالبطاقة لا يظهر هنا: اشتراكه يُفعَّل من رد الدفع، دون إيصال يُراجع.')
                : status === 'pending'
                  ? tt`${totalAll} إيصال في الإجمالي، وكلهم تم اتخاذ القرار فيهم. اختر «الكل» تشوف السجل.`
                  : tt`لا يوجد شيء في الفلتر ده. ${totalAll} إيصال في الإجمالي.`}
            </p>
          </div>
        </div>
      ) : (
        <>
          <div
            role="listbox"
            aria-label={t('الإيصالات')}
            tabIndex={0}
            onKeyDown={onListKeyDown}
            className="stagger flex-1 overflow-y-auto p-2 focus-visible:outline-offset-[-2px]"
          >
            {rows.map((row) => {
              const badge = STATUS_BADGE[row.status === 'rejected' ? 'rejected' : row.status === 'active' ? 'active' : 'pending'];
              return (
                <QueueRow
                  key={row.id}
                  selected={row.id === selectedId}
                  onSelect={() => setSelectedId(row.id)}
                  title={clientLabel(row)}
                  subtitle={[row.coachName ? tt`المدرب ${row.coachName}` : t('المدرب غير معروف'), tierLabel(row)].filter(Boolean).join(' · ')}
                  status={<Badge tone={badge.tone}>{badge.label}</Badge>}
                  meta={
                    <>
                      <span>{formatCents(row.priceCents, row.currency)}</span>
                      <span aria-hidden className="text-fg-dim/50">
                        /
                      </span>
                      <span>
                        {row.uploadedAt
                          ? tt`رُفع ${formatTimestamp(row.uploadedAt)}`
                          : tt`أُنشئ ${formatTimestamp(row.createdAt)}`}
                      </span>
                    </>
                  }
                />
              );
            })}
          </div>
          <div className="border-t border-hairline px-3 py-2">
            <Pagination
              page={page}
              pageSize={RECEIPTS_PAGE_SIZE}
              total={total}
              onPage={(next) => {
                setPage(next);
                setSelectedId(null);
              }}
              kind="receipt"
            />
          </div>
        </>
      )}
    </>
  );

  const detail = selected ? (
    <ReceiptDetail
      key={selected.id}
      row={selected}
      busy={review.isPending && review.variables?.subscriptionId === selected.id}
      result={review.isSuccess && review.variables?.subscriptionId === selected.id ? review.data : null}
      onDecide={(decision, note) => review.mutate({ subscriptionId: selected.id, decision, note })}
    />
  ) : (
    <DetailEmpty
      title={t('لم يتم اختيار شيء')}
      body={t('اختر إيصال من القايمة تقرا التحويل والعميل والخطة، وبعدها تقبله أو ترفضه فقطباب. الأسهم بتنقّل في الطابور.')}
    />
  );

  return (
    <div className="space-y-6">
      <ScreenHeader
        eyebrow={t('الإيصالات')}
        title={t('إيصالات الاشتراك')}
        subtitle={t('العميل حوّل المبلغ ورفع الصورة. القبول يفعّل الاشتراك ويبدأ فترته، والرفض يغلقه بالسبب على السجل. تبقى الإيصالات المقرر فيها هنا مع من قرر.')}
      />

      {review.isError ? (
        <Notice tone="error" title={t('لم يتم القرار')}>
          {review.error.message}
        </Notice>
      ) : null}

      {queue.isError ? (
        <EmptyState
          icon="alert"
          title={t('تعذّرت قراءة الطابور')}
          body={queue.error.message}
          action={
            <Button variant="secondary" onClick={() => void queue.refetch()}>
              {' '}{t('أعد المحاولة')}{' '}</Button>
          }
        />
      ) : (
        <MasterDetail list={list} detail={detail} />
      )}
    </div>
  );
}

function ReceiptDetail(props: {
  row: PendingReceipt;
  busy: boolean;
  result: ReviewDecision | null;
  onDecide: (decision: ReviewDecision, note: string | null) => void;
}) {
  const { row } = props;
  const [note, setNote] = useState('');
  // The decision waits here between the press and the write, so the person
  // reads what it does before it happens.
  const [pending, setPending] = useState<ReviewDecision | null>(null);
  const when = row.uploadedAt ?? row.createdAt;
  const decided = row.status !== 'pending';
  const badge = STATUS_BADGE[row.status === 'rejected' ? 'rejected' : row.status === 'active' ? 'active' : 'pending'];
  return (
    <div className="pane-enter flex min-h-0 flex-1 flex-col">
      <IdentityBand
        initials={initials(row.clientName ?? null)}
        name={clientLabel(row)}
        status={<Badge tone={badge.tone}>{badge.label}</Badge>}
        line={
          <>
            {row.uploadedAt
              ? tt`رُفع ${formatTimestamp(row.uploadedAt)}`
              : tt`أُنشئ ${formatTimestamp(row.createdAt)}`}
          </>
        }
      />

      <div className="min-h-0 flex-1 overflow-y-auto">
        <DetailSections>
          <DetailSection label={t('الاشتراك')}>
            <DetailRow label={t('المدرب')}>
              {row.coachName ?? <DetailMissing>{t('المدرب غير معروف')}</DetailMissing>}
            </DetailRow>
            <DetailRow label={t('الخطة')}>{tierLabel(row)}</DetailRow>
            <DetailRow label={t('القيمة')} mono>
              {row.priceCents === null ? <DetailMissing>{t('لا يوجد سعر على الخطة')}</DetailMissing> : formatCents(row.priceCents, row.currency)}
            </DetailRow>
          </DetailSection>

          <DetailSection label={t('الإيصال')}>
            <DetailRow label={t('التحويل')}>
              <div className="flex items-start gap-4">
                <ReceiptPreview
                  frame
                  tall
                  placeholderSize="small"
                  path={row.receiptPath}
                  bucket={RECEIPTS_BUCKET}
                  amountLabel={row.priceCents === null ? null : formatCents(row.priceCents, row.currency)}
                  alt={tt`التحويل إيصال مرفوع من ${row.clientName ?? t('العميل')}`}
                />
                <div className="min-w-0 pt-0.5">
                  <p className="text-[12px] leading-relaxed text-fg-dim">
                    {row.receiptPath
                      ? t('الصورة التي رفعها كإثبات للتحويل.')
                      : t('لا يوجد إيصال مرفوع. القبول مرفوض من غيره.')}
                  </p>
                </div>
              </div>
            </DetailRow>
          </DetailSection>

          {decided ? (
            <DetailSection label={t('القرار')}>
              <DetailRow label={t('النتيجة')}>
                {row.status === 'rejected' ? t('مرفوض') : t('مقبول')}
                {row.reviewedAt ? tt` في ${formatTimestamp(row.reviewedAt)}` : t('، بلا تاريخ على السجل')}
              </DetailRow>
              <DetailRow label={t('بواسطة')}>
                {row.reviewerName ?? <DetailMissing>{t('حساب غير مقروء الآن')}</DetailMissing>}
              </DetailRow>
              <DetailRow label={t('ملاحظة')}>
                {row.reviewNote ?? <DetailMissing>{t('لا يوجد ملاحظة على القرار')}</DetailMissing>}
              </DetailRow>
            </DetailSection>
          ) : null}
        </DetailSections>
      </div>

      <ActionBar>
        {decided ? (
          <div>
            <p className="text-[13px] text-fg-secondary">
              {row.status === 'rejected' ? t('مرفوض') : t('مقبول')}
              {row.reviewedAt
                ? tt` في ${formatTimestamp(row.reviewedAt)}${row.reviewerName ? tt` بواسطة ${row.reviewerName}` : t(' بواسطة حساب لم يعد مقروءًا')}`
                : t('، بلا تاريخ ولا مراجع على السجل')}
            </p>
            {row.reviewNote ? (
              <p className="mt-1 text-[12px] leading-relaxed text-fg-dim">{t('ملاحظة:')}{' '}{row.reviewNote}</p>
            ) : (
              <p className="mt-1 text-[11px] text-fg-dim">{t('لا يوجد ملاحظة على القرار.')}</p>
            )}
          </div>
        ) : (
          <>
            <div className="flex flex-wrap items-center gap-2">
              <div className="min-w-48 flex-1">
                <Input
                  value={note}
                  onChange={(event) => setNote(event.target.value)}
                  placeholder={t('سبب الرفض، أو ملاحظة للسجل')}
                  aria-label={t('ملاحظة المراجعة')}
                />
              </div>
              <Button
                size="sm"
                loading={props.busy}
                disabled={row.receiptPath === ''}
                title={row.receiptPath === '' ? t('لا يوجد إيصال لقبوله.') : undefined}
                onClick={() => setPending('active')}
              >
                {' '}{t('قبول')}{' '}</Button>
              <Button
                size="sm"
                variant="secondary"
                disabled={props.busy || note.trim() === ''}
                title={note.trim() === '' ? t('الرفض يحتاج سببًا: السبب هو السجل الذي يراه العميل والمدرب.') : undefined}
                onClick={() => setPending('rejected')}
              >
                {' '}{t('رفض')}{' '}</Button>
            </div>

            {props.result ? (
              <p className="mt-3 text-[13px] text-green">
                {props.result === 'active'
                  ? t('تم القبول. الاشتراك نشط وفترته بدأت، والمدرب أصبح بيحسبه عميل.')
                  : t('تم الرفض. السبب على السطر والاشتراك غير نشط.')}
                {` (${DECISION_LABELS[props.result]})`}
              </p>
            ) : null}

            <p className="mt-2 text-[11px] text-fg-dim">{when ? tt`في الطابور من ${formatTimestamp(when)}.` : ''}</p>
          </>
        )}
      </ActionBar>

      <ConfirmDialog
        open={pending !== null}
        title={pending === 'active' ? t('قبول الإيصال؟') : t('رفض الإيصال؟')}
        body={
          pending === 'active'
            ? t('ده مش تعليم على السطر: الاشتراك يتفعّل، وفترته تبدأ من دلوقتي، ودفعة تتقيّد في مالية المنصة، والعميل يشوف الاشتراك شغّال.')
            : t('الاشتراك يتقفل بالسبب اللي كتبته، والسبب يوصل للعميل والمدرب على السجل.')
        }
        facts={[
          { label: t('العميل'), value: clientLabel(row) },
          { label: t('المدرب'), value: row.coachName ?? t('المدرب غير معروف') },
          { label: t('الخطة'), value: tierLabel(row) },
          { label: t('القيمة'), value: formatCents(row.priceCents, row.currency) },
        ]}
        warning={pending === 'active' ? t('مفيش زرار تراجع في الشاشة: التصحيح بعد كده إجراء على الخادم.') : null}
        confirmLabel={pending === 'active' ? t('أيوه، اقبل وافعّل') : t('أيوه، ارفض')}
        busy={props.busy}
        onConfirm={() => {
          const decision = pending;
          setPending(null);
          if (decision === 'active') props.onDecide('active', note.trim() === '' ? null : note.trim());
          if (decision === 'rejected') props.onDecide('rejected', note.trim());
        }}
        onClose={() => setPending(null)}
      />
    </div>
  );
}
