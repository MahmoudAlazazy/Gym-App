import { useState } from 'react';
import { keepPreviousData, useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { APPLICATIONS_PAGE_SIZE, listApplications, reviewApplication } from '../../data/applications';
import { APPLICATION_STATUS_LABELS, type CoachApplication } from '../../domain/application';
import type { ApplicationStatus } from '../../lib/database.types';
import { formatDay, formatTimestamp } from '../../lib/format';
import { Badge } from '../../ui/Badge';
import { Button } from '../../ui/Button';
import { Card } from '../../ui/Card';
import { EmptyState } from '../../ui/EmptyState';
import { Input } from '../../ui/Field';
import { Notice } from '../../ui/Notice';
import { Pagination } from '../../ui/Pagination';
import { ScreenHeader } from '../../ui/ScreenHeader';
import { Skeleton } from '../../ui/Skeleton';
import { ReceiptPreview } from '../receipts/ReceiptPreview';

const FILTERS: { value: ApplicationStatus | ''; label: string }[] = [
  { value: 'pending', label: 'Pending' },
  { value: 'approved', label: 'Approved' },
  { value: 'rejected', label: 'Rejected' },
  { value: 'draft', label: 'Drafts' },
  { value: '', label: 'All' },
];

const STATUS_TONE = { pending: 'gold', approved: 'green', rejected: 'red', draft: 'neutral' } as const;

export default function ApplicationsPage() {
  const [status, setStatus] = useState<ApplicationStatus | ''>('pending');
  const [page, setPage] = useState(0);
  const queryClient = useQueryClient();

  const applications = useQuery({
    queryKey: ['applications', status, page],
    queryFn: () => listApplications({ status: status === '' ? null : status, page }),
    placeholderData: keepPreviousData,
  });

  const review = useMutation({
    mutationFn: (input: { applicationId: string; approve: boolean; note: string | null }) => reviewApplication(input),
    onSuccess: async () => {
      await queryClient.invalidateQueries({ queryKey: ['applications'] });
      await queryClient.invalidateQueries({ queryKey: ['overview'] });
      await queryClient.invalidateQueries({ queryKey: ['coaches'] });
    },
  });

  const rows = applications.data?.rows ?? [];

  return (
    <div className="space-y-6">
      <ScreenHeader
        eyebrow="Applications"
        title="Coach applications"
        subtitle="Approving one promotes the applicant's profile to coach and writes his directory row. Rejecting one only closes the application."
      />

      <div className="flex flex-wrap items-center gap-1.5">
        {FILTERS.map((filter) => (
          <button
            key={filter.label}
            type="button"
            onClick={() => {
              setStatus(filter.value);
              setPage(0);
            }}
            className={
              status === filter.value
                ? 'rounded-full border border-red/40 bg-red/10 px-3.5 py-1.5 text-[12px] font-semibold text-red'
                : 'rounded-full border border-hairline px-3.5 py-1.5 text-[12px] font-semibold text-fg-secondary hover:text-fg'
            }
          >
            {filter.label}
          </button>
        ))}
      </div>

      {review.isError ? (
        <Notice tone="error" title="The review did not go through">
          {review.error.message}
        </Notice>
      ) : null}

      {applications.isError ? (
        <EmptyState
          title="Could not read the applications"
          body={applications.error.message}
          action={<Button variant="secondary" onClick={() => void applications.refetch()}>Try again</Button>}
        />
      ) : applications.isPending ? (
        <div className="space-y-3">
          {Array.from({ length: 3 }, (_, index) => (
            <Skeleton key={index} className="h-48 w-full rounded-[20px]" />
          ))}
        </div>
      ) : rows.length === 0 ? (
        <EmptyState
          title={status === 'pending' ? 'Nothing waiting for review' : 'No application in this filter'}
          body={
            applications.data.totalAll === 0
              ? 'The table reads back zero rows in every status. If applicants have signed up, that is the missing admin read policy rather than an empty queue: coach_applications lets an applicant read only his own row. Run supabase/19-admin-console.sql.'
              : `${applications.data.totalAll} applications exist in total, and none in this filter.`
          }
        />
      ) : (
        <>
          <div className="space-y-3">
            {rows.map((application) => (
              <ApplicationCard
                key={application.id}
                application={application}
                busy={review.isPending && review.variables?.applicationId === application.id}
                onReview={(approve, note) => review.mutate({ applicationId: application.id, approve, note })}
                lastResult={
                  review.isSuccess && review.variables?.applicationId === application.id
                    ? review.data
                    : null
                }
              />
            ))}
          </div>
          <Pagination
            page={page}
            pageSize={APPLICATIONS_PAGE_SIZE}
            total={applications.data.total}
            onPage={setPage}
            noun={applications.data.total === 1 ? 'application' : 'applications'}
          />
        </>
      )}
    </div>
  );
}

function ApplicationCard(props: {
  application: CoachApplication;
  busy: boolean;
  onReview: (approve: boolean, note: string | null) => void;
  lastResult: string | null;
}) {
  const { application } = props;
  const [note, setNote] = useState('');
  const open = application.status === 'pending' || application.status === 'draft';

  return (
    <Card className="p-5">
      <div className="flex flex-wrap items-start justify-between gap-3">
        <div>
          <div className="flex flex-wrap items-center gap-2">
            <p className="text-sm font-semibold text-fg">{application.fullName ?? 'Unnamed applicant'}</p>
            <Badge tone={STATUS_TONE[application.status]}>{APPLICATION_STATUS_LABELS[application.status]}</Badge>
          </div>
          <p className="mt-1 text-[11px] text-fg-dim">
            {[application.email, application.phone, application.country].filter(Boolean).join(' · ') || 'no contact details'}
          </p>
        </div>
        <p className="text-[11px] text-fg-dim">
          {application.submittedAt ? `Submitted ${formatTimestamp(application.submittedAt)}` : `Created ${formatDay(application.createdAt)}`}
        </p>
      </div>

      <dl className="mt-4 grid gap-3 sm:grid-cols-3">
        <div>
          <dt className="eyebrow text-[9px]">Specialities</dt>
          <dd className="mt-1 text-[13px] text-fg-secondary">
            {application.specialities.length > 0 ? application.specialities.join(', ') : '—'}
          </dd>
        </div>
        <div>
          <dt className="eyebrow text-[9px]">Years</dt>
          <dd className="mt-1 text-[13px] text-fg-secondary">{application.yearsExperience ?? '—'}</dd>
        </div>
        <div>
          <dt className="eyebrow text-[9px]">Verification document</dt>
          <dd className="mt-1 break-all text-[11px] text-fg-secondary">{application.verificationPath ?? 'not uploaded'}</dd>
        </div>
      </dl>

      {application.bio ? <p className="mt-3 text-[13px] leading-relaxed text-fg-secondary">{application.bio}</p> : null}
      {application.certifications ? (
        <p className="mt-2 text-[11px] text-fg-dim">Certifications: {application.certifications}</p>
      ) : null}

      <div className="mt-4 border-t border-hairline pt-4">
        <p className="eyebrow text-[9px]">Transfer receipt</p>
        <div className="mt-2">
          <ReceiptPreview path={application.verificationPath} />
        </div>
      </div>

      {application.reviewedAt ? (
        <p className="mt-3 text-[11px] text-fg-dim">
          Reviewed {formatTimestamp(application.reviewedAt)}
          {application.reviewNote ? ` · ${application.reviewNote}` : ''}
        </p>
      ) : null}

      {open ? (
        <div className="mt-4 flex flex-wrap items-center gap-2 border-t border-hairline pt-4">
          <div className="min-w-48 flex-1">
            <Input
              value={note}
              onChange={(event) => setNote(event.target.value)}
              placeholder="Note for the record (optional)"
              aria-label="Review note"
            />
          </div>
          <Button
            size="sm"
            loading={props.busy}
            disabled={application.verificationPath === null}
            title={
              application.verificationPath === null
                ? 'The database refuses an approval with no verification document.'
                : undefined
            }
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
      ) : null}

      {props.lastResult ? (
        <p className="mt-3 text-[13px] text-green">
          {props.lastResult === 'approved'
            ? 'Approved. His profile is now a coach and his directory row is written, unlisted until he publishes it.'
            : 'Rejected. The application is closed and his account is unchanged.'}
        </p>
      ) : null}
    </Card>
  );
}
