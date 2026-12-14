import { useState } from 'react';
import { keepPreviousData, useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { APPLICATIONS_PAGE_SIZE, listApplications, reviewApplication } from '../../data/applications';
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
import { DocumentLink } from '../receipts/DocumentLink';
import { ReceiptPreview } from '../receipts/ReceiptPreview';

const FILTERS: { value: ApplicationStatus | ''; label: string }[] = [
  { value: 'pending', label: 'تحت المراجعة' },
  { value: 'approved', label: 'مقبول' },
  { value: 'rejected', label: 'مرفوض' },
  { value: 'draft', label: 'مسودات' },
  { value: '', label: 'All' },
];

const STATUS_TONE = { pending: 'gold', approved: 'green', rejected: 'red', draft: 'neutral' } as const;

/** "waiting 3 days" for a pending row; the decision date for a decided one. */
function waitingLabel(application: CoachApplication): string {
  const from = application.submittedAt ?? application.createdAt;
  const days = Math.max(0, Math.floor((Date.now() - new Date(from).getTime()) / 86_400_000));
  if (application.status !== 'pending' && application.status !== 'draft') {
    return application.reviewedAt ? `تم اتخاذ القرار ${formatDay(application.reviewedAt)}` : 'تم اتخاذ القرار';
  }
  if (days === 0) return 'مستني من اليوم';
  return days === 1 ? 'مستني يوم' : `مستني ${days} أيام`;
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
              {status === 'pending' ? 'لا شيء بانتظار المراجعة مراجعة' : 'لا يوجد طلب في الفلتر ده'}
            </p>
            <p className="mt-1.5 text-[11px] leading-relaxed text-fg-dim">
              {totalAll === 0
                ? 'الجدول يرجع صفر صفوف في كل الحالات، وهذه صلاحية قراءة ناقصة لا طابور فارغ.'
                : `${totalAll} طلب في الإجمالي، ولا يوجد ولا واحد في الفلتر ده.`}
            </p>
          </div>
        </div>
      ) : (
        <>
          <div
            role="listbox"
            aria-label="طلبات المدربين"
            tabIndex={0}
            onKeyDown={onListKeyDown}
            className="stagger flex-1 overflow-y-auto p-2 focus-visible:outline-offset-[-2px]"
          >
            {rows.map((application) => (
              <QueueRow
                key={application.id}
                selected={application.id === selectedId}
                onSelect={() => setSelectedId(application.id)}
                title={application.fullName ?? 'متقدم من غير اسم'}
                subtitle={application.email ?? 'لا يوجد بريد'}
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
      title="لا يوجد شيء مختارة"
      body="اختر طلب من القايمة تقرا تفاصيله وتفتح الإيصال وتقرر. الأسهم بتنقّل في الطابور."
    />
  );

  return (
    <div className="space-y-6">
      <ScreenHeader
        eyebrow="طلبات المدربين"
        title="طلبات المدربين"
        subtitle="القبول يرفع ملف المتقدم إلى مدرب ويكتب صفه في الدليل، والرفض يغلق الطلب فقط."
      />

      {review.isError ? (
        <Notice tone="error" title="المراجعة ما تمتش">
          {review.error.message}
        </Notice>
      ) : null}

      {applications.isError ? (
        <EmptyState
          icon="alert"
          title="تعذّرت قراءة الطلبات"
          body={applications.error.message}
          action={
            <Button variant="secondary" onClick={() => void applications.refetch()}>
              Try again
            </Button>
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
  const open = application.status === 'pending' || application.status === 'draft';
  return (
    <div className="pane-enter flex min-h-0 flex-1 flex-col">
      <IdentityBand
        initials={initials(application.fullName)}
        name={application.fullName ?? 'متقدم من غير اسم'}
        status={<Badge tone={STATUS_TONE[application.status]}>{APPLICATION_STATUS_LABELS[application.status]}</Badge>}
        line={
          <>
            {application.submittedAt ? `Submitted ${formatTimestamp(application.submittedAt)}` : `Created ${formatDay(application.createdAt)}`}
            {open ? <span className="text-gold/90">{` / ${waitingLabel(application)}`}</span> : null}
          </>
        }
      />

      <div className="min-h-0 flex-1 overflow-y-auto">
        <DetailSections>
          <DetailSection label="التواصل">
            <DetailRow label="البريد الإلكتروني">{application.email ?? <DetailMissing>غير مذكور</DetailMissing>}</DetailRow>
            <DetailRow label="الموبايل">{application.phone ?? <DetailMissing>غير مذكور</DetailMissing>}</DetailRow>
            <DetailRow label="البلد">{application.country ?? <DetailMissing>غير مذكور</DetailMissing>}</DetailRow>
            {application.dateOfBirth ? (
              <DetailRow label="تاريخ الميلاد">{formatDay(application.dateOfBirth)}</DetailRow>
            ) : null}
          </DetailSection>

          <DetailSection label="التدريب">
            <DetailRow label="سنين الخبرة" mono>
              {application.yearsExperience === null ? <DetailMissing>غير مذكور</DetailMissing> : application.yearsExperience}
            </DetailRow>
            <DetailRow label="التخصصات">
              <DetailPills items={application.specialities} empty="none" />
            </DetailRow>
            <DetailRow label="الشهادات">
              <DetailItems items={splitItems(application.certifications)} empty="none" />
            </DetailRow>
            <DetailRow label="كلامه">
              {application.bio ? (
                <span className="block border-s-2 border-red/50 ps-3 leading-relaxed">{application.bio}</span>
              ) : (
                <DetailMissing>لم يكتب شيئًا هنا.</DetailMissing>
              )}
            </DetailRow>
          </DetailSection>

          <DetailSection label="المستندات">
            <DetailRow label="إثبات التحويل">
              <div className="flex items-start gap-4">
                <ReceiptPreview frame compact placeholderSize="small" path={application.verificationPath} />
                <div className="min-w-0 pt-0.5">
                  <p className="text-[12px] leading-relaxed text-fg-dim">
                    {application.verificationPath
                      ? 'الصورة التي رفعها كإثبات للتحويل.'
                      : 'لا يوجد مستند مرفوع، والقبول مرفوض من غير مستند.'}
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
                  placeholder="ملاحظة للسجل (اختياري)"
                  aria-label="ملاحظة المراجعة"
                />
              </div>
              <Button
                size="sm"
                loading={props.busy}
                disabled={application.verificationPath === null}
                title={application.verificationPath === null ? 'قاعدة البيانات بترفض القبول من غير مستند إثبات.' : undefined}
                onClick={() => props.onReview(true, note.trim() === '' ? null : note.trim())}
              >
                Approve
              </Button>
              <Button
                size="sm"
                variant="secondary"
                disabled={props.busy}
                onClick={() => props.onReview(false, note.trim() === '' ? null : note.trim())}
              >
                Reject
              </Button>
            </div>
            {props.result ? (
              <p className="mt-3 text-[13px] text-green">
                {props.result === 'approved'
                  ? 'تم القبول. بروفايله أصبح مدرب وصفه في الدليل اتكتب، غير ظاهر لحد ما ينشره.'
                  : 'تم الرفض. الطلب اتقفل وحسابه كما هو.'}
              </p>
            ) : null}
          </>
        ) : (
          <div>
            <p className="text-[13px] text-fg-secondary">
              {application.status === 'rejected' ? 'مرفوض' : 'مقبول'}
              {application.reviewedAt ? ` on ${formatTimestamp(application.reviewedAt)}` : ''}
              {application.reviewedByName ? ` by ${application.reviewedByName}` : application.reviewedAt ? ' by an account that is no longer readable' : ''}
            </p>
            {application.reviewNote ? (
              <p className="mt-1 text-[12px] leading-relaxed text-fg-dim">Note: {application.reviewNote}</p>
            ) : (
              <p className="mt-1 text-[11px] text-fg-dim">لا يوجد ملاحظة على القرار.</p>
            )}
          </div>
        )}
      </ActionBar>
    </div>
  );
}
