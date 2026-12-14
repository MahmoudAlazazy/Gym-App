import { useState } from 'react';
import { keepPreviousData, useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useIdentity } from '../../app/identity';
import { RECEIPTS_BUCKET } from '../../data/receipts';
import { RECEIPTS_PAGE_SIZE, listPendingReceipts, reviewReceipt } from '../../data/subscriptionReceipts';
import { DECISION_LABELS, tierLabel, type PendingReceipt, type ReviewDecision } from '../../domain/subscriptionReceipt';
import { formatCents } from '../../domain/money';
import { formatTimestamp } from '../../lib/format';
import { Button } from '../../ui/Button';
import { Card } from '../../ui/Card';
import { EmptyState } from '../../ui/EmptyState';
import { Input } from '../../ui/Field';
import { Notice } from '../../ui/Notice';
import { Pagination } from '../../ui/Pagination';
import { ScreenHeader } from '../../ui/ScreenHeader';
import { Skeleton } from '../../ui/Skeleton';
import { ReceiptPreview } from '../receipts/ReceiptPreview';

/** A missing column means the receipt delta has not been run on this project. */
function isMissingSchema(message: string): boolean {
  return /receipt_path|reviewed_by|column .* does not exist|PGRST204|42703/i.test(message);
}

export default function SubscriptionReceiptsPage() {
  const identity = useIdentity();
  const [page, setPage] = useState(0);
  const queryClient = useQueryClient();

  const queue = useQuery({
    queryKey: ['receipt-queue', page],
    queryFn: () => listPendingReceipts(page),
    placeholderData: keepPreviousData,
  });

  const review = useMutation({
    mutationFn: (input: { subscriptionId: string; decision: ReviewDecision; note: string | null }) =>
      reviewReceipt({ ...input, reviewerId: identity.userId }),
    onSuccess: async () => {
      await queryClient.invalidateQueries({ queryKey: ['receipt-queue'] });
      await queryClient.invalidateQueries({ queryKey: ['overview'] });
      await queryClient.invalidateQueries({ queryKey: ['money'] });
      await queryClient.invalidateQueries({ queryKey: ['clients'] });
    },
  });

  const rows = queue.data?.rows ?? [];

  return (
    <div className="space-y-6">
      <ScreenHeader
        eyebrow="Receipts"
        title="Subscription receipts"
        subtitle="A client transferred the money and uploaded the picture. Approving turns the subscription active and starts its period; refusing closes it with the reason on the record."
      />

      {review.isError ? (
        <Notice tone="error" title="The decision did not go through">
          {review.error.message}
        </Notice>
      ) : null}

      {queue.isError ? (
        isMissingSchema(queue.error.message) ? (
          <Notice tone="warn" title="The receipt columns are not on this project yet">
            {queue.error.message}
            <br />
            This screen reads subscriptions.receipt_path and the review columns, which the
            subscription-receipts delta adds. Run it, then reload.
          </Notice>
        ) : (
          <EmptyState
            title="Could not read the queue"
            body={queue.error.message}
            action={
              <Button variant="secondary" onClick={() => void queue.refetch()}>
                Try again
              </Button>
            }
          />
        )
      ) : queue.isPending ? (
        <div className="space-y-3">
          {Array.from({ length: 2 }, (_, index) => (
            <Skeleton key={index} className="h-64 w-full rounded-[20px]" />
          ))}
        </div>
      ) : rows.length === 0 ? (
        <EmptyState
          title="No receipt is waiting"
          body={
            queue.data.total === 0
              ? 'Nothing is pending with a picture attached. A client who pays by card never appears here: his subscription goes active from the payment callback, with no receipt to judge.'
              : 'No receipt on this page. Go back to the first page.'
          }
        />
      ) : (
        <>
          <div className="space-y-3">
            {rows.map((row) => (
              <ReceiptCard
                key={row.id}
                row={row}
                busy={review.isPending && review.variables?.subscriptionId === row.id}
                onDecide={(decision, note) => review.mutate({ subscriptionId: row.id, decision, note })}
                result={
                  review.isSuccess && review.variables?.subscriptionId === row.id ? review.data : null
                }
              />
            ))}
          </div>
          <Pagination
            page={page}
            pageSize={RECEIPTS_PAGE_SIZE}
            total={queue.data.total}
            onPage={setPage}
            noun={queue.data.total === 1 ? 'receipt' : 'receipts'}
          />
        </>
      )}
    </div>
  );
}

function ReceiptCard(props: {
  row: PendingReceipt;
  busy: boolean;
  onDecide: (decision: ReviewDecision, note: string | null) => void;
  result: ReviewDecision | null;
}) {
  const { row } = props;
  const [note, setNote] = useState('');
  const when = row.uploadedAt ?? row.createdAt;

  return (
    <Card className="p-5">
      <div className="flex flex-wrap items-start justify-between gap-3">
        <div>
          <p className="text-sm font-semibold text-fg" title={row.clientNameState === 'unreadable' ? 'The profiles row for this client was not readable. If the subscription is visible and the name is not, the admin select policy on profiles is the thing to check.' : undefined}>
            {row.clientNameState === 'ok'
              ? row.clientName
              : row.clientNameState === 'no-name'
                ? 'Profile has no name'
                : 'Name not readable'}
          </p>
          <p className="mt-1 text-[11px] text-fg-dim">
            {row.coachName ? `Coach ${row.coachName}` : 'coach unknown'} · {tierLabel(row)}
          </p>
        </div>
        <div className="text-right">
          <p className="text-sm font-semibold text-fg">{formatCents(row.priceCents, row.currency)}</p>
          <p className="mt-1 text-[11px] text-fg-dim">
            {row.uploadedAt ? `Uploaded ${formatTimestamp(row.uploadedAt)}` : `Created ${formatTimestamp(row.createdAt)}`}
          </p>
        </div>
      </div>

      <div className="mt-4 border-t border-hairline pt-4">
        <p className="eyebrow text-[9px]">Transfer receipt</p>
        <div className="mt-2">
          <ReceiptPreview
            path={row.receiptPath}
            bucket={RECEIPTS_BUCKET}
            emptyText="The subscription has no receipt attached."
            emptyHint="Without one there is nothing to approve: refuse it and ask the client to upload the picture."
            alt={`Transfer receipt uploaded by ${row.clientName ?? 'the client'}`}
          />
        </div>
      </div>

      <div className="mt-4 flex flex-wrap items-center gap-2 border-t border-hairline pt-4">
        <div className="min-w-48 flex-1">
          <Input
            value={note}
            onChange={(event) => setNote(event.target.value)}
            placeholder="Reason for a refusal, or a note for the record"
            aria-label="Review note"
          />
        </div>
        <Button
          size="sm"
          loading={props.busy}
          disabled={row.receiptPath === ''}
          title={row.receiptPath === '' ? 'There is no receipt to approve.' : undefined}
          onClick={() => props.onDecide('active', note.trim() === '' ? null : note.trim())}
        >
          Approve
        </Button>
        <Button
          size="sm"
          variant="secondary"
          disabled={props.busy || note.trim() === ''}
          title={
            note.trim() === ''
              ? 'A refusal needs a reason: the reason is the record the client and the coach see.'
              : undefined
          }
          onClick={() => props.onDecide('rejected', note.trim())}
        >
          Refuse
        </Button>
      </div>

      {props.result ? (
        <p className="mt-3 text-[13px] text-green">
          {props.result === 'active'
            ? 'Approved. The subscription is active and its period started; the coach counts him as a client.'
            : 'Refused. The reason is on the row and the subscription is not active.'}
          {` (${DECISION_LABELS[props.result]})`}
        </p>
      ) : null}

      <p className="mt-2 text-[11px] text-fg-dim">{when ? `In the queue since ${formatTimestamp(when)}.` : ''}</p>
    </Card>
  );
}
