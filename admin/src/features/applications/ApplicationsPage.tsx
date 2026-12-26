import { useState } from 'react';
import { keepPreviousData, useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { APPLICATIONS_PAGE_SIZE, listApplications, reviewApplication } from '../../data/applications';
import { offerUndo } from '../../lib/undo';
import { APPLICATION_STATUS_LABELS, type CoachApplication } from '../../domain/application';
import type { ApplicationStatus } from '../../lib/database.types';
import { formatDay, formatTimestamp } from '../../lib/format';
import { Badge } from '../../ui/Badge';
import { Button } from '../../ui/Button';
import { EmptyState } from '../../ui/EmptyState';
import { Input } from '../../ui/Field';
import { DetailItems, DetailMissing, DetailPills, DetailRow, DetailSection, DetailSections, splitItems } from '../../ui/Detail';
import { ActionBar, DetailEmpty, IdentityBand, MasterDetail, QueueRow } from '../../ui/MasterDetail';
import { Notice } from '../../ui/Notice';
import { Pagination } from '../../ui/Pagination';
import { ScreenHeader } from '../../ui/ScreenHeader';
import { Skeleton } from '../../ui/Skeleton';
import { ConfirmDialog } from '../../ui/ConfirmDialog';
import { DocumentLink } from '../receipts/DocumentLink';
import { ReceiptPreview } from '../receipts/ReceiptPreview';
import { t, tt } from '../../lib/copy';

const FILTERS: { value: ApplicationStatus | ''; label: string }[] = [
  { value: 'pending', get label() { return t('تحت المراجعة'); } },
  { value: 'approved', get label() { return t('مقبول'); } },
  { value: 'rejected', get label() { return t('مرفوض'); } },
  { value: 'draft', get label() { return t('مسودات'); } },
  { value: '', get label() { return t('الكل'); } },
];

const STATUS_TONE = { pending: 'gold', approved: 'green', rejected: 'red', draft: 'neutral' } as const;

/** "waiting 3 days" for a pending row; the decision date for a decided one. */
function waitingLabel(application: CoachApplication): string {
  const from = application.submittedAt ?? application.createdAt;
  const days = Math.max(0, Math.floor((Date.now() - new Date(from).getTime()) / 86_400_000));
  if (application.status !== 'pending' && application.status !== 'draft') {
    return application.reviewedAt ? tt`تم اتخاذ القرار ${formatDay(application.reviewedAt)}` : t('تم اتخاذ القرار');
  }
  if (days === 0) return t('مستني من اليوم');
  return days === 1 ? t('مستني يوم') : tt`مستني ${days} أيام`;
}

/** The initials a monogram is built from, at most two. */
export function initials(name: string | null): string {
  const parts = (name ?? '').trim().split(/\s+/).filter(Boolean);
  if (parts.length === 0) return '?';
  const first = parts[0][0] ?? '';
  const last = parts.length > 1 ? parts[parts.length - 1][0] ?? '' : '';
  return (first + last).toUpperCase();
}

export default function ApplicationsPage() {
  const [status, setStatus] = useState<ApplicationStatus | ''>('pending');
  const [page, setPage] = useState(0);
  const [selectedId, setSelectedId] = useState<string | null>(null);
  const queryClient = useQueryClient();

  const applications = useQuery({
    queryKey: ['applications', status, page],
    queryFn: () => listApplications({ status: status === '' ? null : status, page }),
    placeholderData: keepPreviousData,
  });

  const review = useMutation({
    mutationFn: (input: { applicationId: string; approve: boolean; note: string | null }) => reviewApplication(input),
    onSuccess: async () => {
      offerUndo({
        message: t('قرار طلب المدرب'),
        onUndo: null,
        noUndoReason: t('الإجراء ده بيسجّل حركة على السيرفر ومفيش رجوع من الشاشة: التصحيح إجراء على السيرفر.'),
      });
      setSelectedId(null);
      await queryClient.invalidateQueries({ queryKey: ['applications'] });
      await queryClient.invalidateQueries({ queryKey: ['overview'] });
      await queryClient.invalidateQueries({ queryKey: ['coaches'] });
    },
  });

  const rows = applications.data?.rows ?? [];
  const total = applications.data?.total ?? 0;
  const totalAll = applications.data?.totalAll ?? 0;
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

      {applications.isPending ? (
        <div className="space-y-1.5 p-2">
          {Array.from({ length: 6 }, (_, index) => (
            <Skeleton key={index} className="h-[68px] w-full rounded-inner" />
          ))}
        </div>
      ) : rows.length === 0 ? (
        <div className="flex flex-1 items-center justify-center p-6 text-center">
          <div>
            <p className="text-sm font-semibold text-fg-secondary">
              {status === 'pending' ? t('لا شيء بانتظار المراجعة') : t('لا يوجد طلب في الفلتر ده')}
            </p>
            <p className="mt-1.5 text-[11px] leading-relaxed text-fg-dim">
              {totalAll === 0
                ? t('الجدول يرجع صفر صفوف في كل الحالات، وهذه صلاحية قراءة ناقصة لا طابور فارغ.')
                : tt`${totalAll} طلب في الإجمالي، ولا يوجد ولا واحد في الفلتر ده.`}
            </p>
          </div>
        </div>
      ) : (
        <>
          <div
            role="listbox"
            aria-label={t('طلبات المدربين')}
            tabIndex={0}
            onKeyDown={onListKeyDown}
            className="stagger flex-1 overflow-y-auto p-2 focus-visible:outline-offset-[-2px]"
          >
            {rows.map((application) => (
              <QueueRow
                key={application.id}
                selected={application.id === selectedId}
                onSelect={() => setSelectedId(application.id)}
                title={application.fullName ?? t('متقدم من غير اسم')}
                subtitle={application.email ?? t('لا يوجد بريد')}
                status={<Badge tone={STATUS_TONE[application.status]}>{APPLICATION_STATUS_LABELS[application.status]}</Badge>}
                meta={
                  <>
                    <span>{application.submittedAt ? formatDay(application.submittedAt) : formatDay(application.createdAt)}</span>
                    <span aria-hidden className="text-fg-dim/50">
                      /
                    </span>
                    <span className={application.status === 'pending' ? 'text-gold/90' : undefined}>{waitingLabel(application)}</span>
                  </>
                }
              />
            ))}
          </div>
          <div className="border-t border-hairline px-3 py-2">
            <Pagination
              page={page}
              pageSize={APPLICATIONS_PAGE_SIZE}
              total={total}
              onPage={(next) => {
                setPage(next);
                setSelectedId(null);
              }}
              kind="application"
            />
          </div>
        </>
      )}
    </>
  );

  const detail = selected ? (
    <ApplicationDetail
      key={selected.id}
      application={selected}
      busy={review.isPending && review.variables?.applicationId === selected.id}
      result={review.isSuccess && review.variables?.applicationId === selected.id ? review.data : null}
      onReview={(approve, note) => review.mutate({ applicationId: selected.id, approve, note })}
    />
  ) : (
    <DetailEmpty
      title={t('لم يتم اختيار شيء')}
      body={t('اختر طلب من القايمة تقرا تفاصيله وتفتح الإيصال وتقرر. الأسهم بتنقّل في الطابور.')}
    />
  );

  return (
    <div className="space-y-6">
      <ScreenHeader
        eyebrow={t('طلبات المدربين')}
        title={t('طلبات المدربين')}
        subtitle={t('القبول يرفع ملف المتقدم إلى مدرب ويكتب صفه في الدليل، والرفض يغلق الطلب فقط.')}
      />

      {review.isError ? (
        <Notice tone="error" title={t('المراجعة ما تمتش')}>
          {review.error.message}
        </Notice>
      ) : null}

      {applications.isError ? (
        <EmptyState
          icon="alert"
          title={t('تعذّرت قراءة الطلبات')}
          body={applications.error.message}
          action={
            <Button variant="secondary" onClick={() => void applications.refetch()}>
              {' '}{t('أعد المحاولة')}{' '}</Button>
          }
        />
      ) : (
        <MasterDetail list={list} detail={detail} />
      )}
    </div>
  );
}

function ApplicationDetail(props: {
  application: CoachApplication;
  busy: boolean;
  result: string | null;
  onReview: (approve: boolean, note: string | null) => void;
}) {
  const { application } = props;
  const [note, setNote] = useState('');
  const [pending, setPending] = useState<'approve' | 'reject' | null>(null);
  const open = application.status === 'pending' || application.status === 'draft';
  return (
    <div className="pane-enter flex min-h-0 flex-1 flex-col">
      <IdentityBand
        initials={initials(application.fullName)}
        name={application.fullName ?? t('متقدم من غير اسم')}
        status={<Badge tone={STATUS_TONE[application.status]}>{APPLICATION_STATUS_LABELS[application.status]}</Badge>}
        line={
          <>
            {application.submittedAt
              ? tt`أُرسل ${formatTimestamp(application.submittedAt)}`
              : tt`أُنشئ ${formatDay(application.createdAt)}`}
            {open ? <span className="text-gold/90">{tt` / ${waitingLabel(application)}`}</span> : null}
          </>
        }
      />

      <div className="min-h-0 flex-1 overflow-y-auto">
        <DetailSections>
          <DetailSection label={t('التواصل')}>
            <DetailRow label={t('البريد الإلكتروني')}>{application.email ?? <DetailMissing>{t('غير مذكور')}</DetailMissing>}</DetailRow>
            <DetailRow label={t('الموبايل')}>{application.phone ?? <DetailMissing>{t('غير مذكور')}</DetailMissing>}</DetailRow>
            <DetailRow label={t('البلد')}>{application.country ?? <DetailMissing>{t('غير مذكور')}</DetailMissing>}</DetailRow>
            {application.dateOfBirth ? (
              <DetailRow label={t('تاريخ الميلاد')}>{formatDay(application.dateOfBirth)}</DetailRow>
            ) : null}
          </DetailSection>

          <DetailSection label={t('التدريب')}>
            <DetailRow label={t('سنين الخبرة')} mono>
              {application.yearsExperience === null ? <DetailMissing>{t('غير مذكور')}</DetailMissing> : application.yearsExperience}
            </DetailRow>
            <DetailRow label={t('التخصصات')}>
              <DetailPills items={application.specialities} empty="none" />
            </DetailRow>
            <DetailRow label={t('الشهادات')}>
              <DetailItems items={splitItems(application.certifications)} empty="none" />
            </DetailRow>
            <DetailRow label={t('كلامه')}>
              {application.bio ? (
                <span className="block border-s-2 border-red/50 ps-3 leading-relaxed">{application.bio}</span>
              ) : (
                <DetailMissing>{t('لم يكتب شيئًا هنا.')}</DetailMissing>
              )}
            </DetailRow>
          </DetailSection>

          <DetailSection label={t('المستندات')}>
            <DetailRow label={t('إثبات التحويل')}>
              <div className="flex items-start gap-4">
                <ReceiptPreview frame compact placeholderSize="small" path={application.verificationPath} />
                <div className="min-w-0 pt-0.5">
                  <p className="text-[12px] leading-relaxed text-fg-dim">
                    {application.verificationPath
                      ? t('الصورة التي رفعها كإثبات للتحويل.')
                      : t('لا يوجد مستند مرفوع، والقبول مرفوض من غير مستند.')}
                  </p>
                  {application.verificationPath ? (
                    <div className="mt-2">
                      <DocumentLink path={application.verificationPath} />
                    </div>
                  ) : null}
                </div>
              </div>
            </DetailRow>
          </DetailSection>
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
                  placeholder={t('ملاحظة للسجل (اختياري)')}
                  aria-label={t('ملاحظة المراجعة')}
                />
              </div>
              <Button
                size="sm"
                loading={props.busy}
                disabled={application.verificationPath === null}
                title={application.verificationPath === null ? t('قاعدة البيانات بترفض القبول من غير مستند إثبات.') : undefined}
                onClick={() => setPending('approve')}
              >
                {' '}{t('قبول')}{' '}</Button>
              <Button
                size="sm"
                variant="secondary"
                disabled={props.busy}
                onClick={() => setPending('reject')}
              >
                {' '}{t('رفض')}{' '}</Button>
            </div>
            {props.result ? (
              <p className="mt-3 text-[13px] text-green">
                {props.result === 'approved'
                  ? t('تم القبول. بروفايله أصبح مدرب وصفه في الدليل اتكتب، غير ظاهر لحد ما ينشره.')
                  : t('تم الرفض. الطلب اتقفل وحسابه كما هو.')}
              </p>
            ) : null}
          </>
        ) : (
          <div>
            <p className="text-[13px] text-fg-secondary">
              {application.status === 'rejected' ? t('مرفوض') : t('مقبول')}
              {application.reviewedAt ? tt` في ${formatTimestamp(application.reviewedAt)}` : ''}
              {application.reviewedByName
                ? tt` بواسطة ${application.reviewedByName}`
                : application.reviewedAt
                  ? t(' بواسطة حساب لم يعد مقروءًا')
                  : ''}
            </p>
            {application.reviewNote ? (
              <p className="mt-1 text-[12px] leading-relaxed text-fg-dim">{t('ملاحظة:')}{' '}{application.reviewNote}</p>
            ) : (
              <p className="mt-1 text-[11px] text-fg-dim">{t('لا يوجد ملاحظة على القرار.')}</p>
            )}
          </div>
        )}
      </ActionBar>

      <ConfirmDialog
        open={pending !== null}
        title={pending === 'approve' ? t('قبول الطلب؟') : t('رفض الطلب؟')}
        body={
          pending === 'approve'
            ? t('القبول بيرقّي الحساب لمدرب، ويكتب صفه في الدليل، ويبعتله بريد بالنتيجة. القرار مش بيتلغى من الكونسول.')
            : t('الرفض بيقفل الطلب بس، والحساب بيفضل زي ما هو، والسبب اللي كتبته يوصل للمتقدم.')
        }
        facts={[
          { label: t('المتقدم'), value: application.fullName ?? t('متقدم من غير اسم') },
          { label: t('البريد الإلكتروني'), value: application.email ?? t('غير مذكور') },
          { label: t('الموبايل'), value: application.phone ?? t('غير مذكور') },
        ]}
        warning={pending === 'approve' ? t('الترقية مش بترجع بضغطة: إرجاع الحساب لعميل إجراء على الخادم.') : null}
        confirmLabel={pending === 'approve' ? t('أيوه، اقبل ورقّي') : t('أيوه، ارفض')}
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
