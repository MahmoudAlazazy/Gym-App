import { useEffect, useState } from 'react';
import { useQuery } from '@tanstack/react-query';
import { COACH_DOCS_BUCKET, receiptUrl } from '../../data/receipts';
import { Button } from '../../ui/Button';
import { Icon } from '../../ui/Icon';
import { Skeleton } from '../../ui/Skeleton';

/**
 * The receipt a person transferred money against, shown before the approve and
 * reject buttons because the decision is about this image.
 *
 * One component for both queues: the coach application's verification document
 * in `coach-docs`, and a client's subscription receipt in `receipts`.
 */
export function ReceiptPreview({
  path,
  bucket = COACH_DOCS_BUCKET,
  emptyText = 'No receipt attached to this application.',
  emptyHint = 'Approving needs one: the review is about the transfer, not the bio.',
  alt = 'Transfer receipt uploaded by the applicant',
}: {
  path: string | null;
  bucket?: string;
  emptyText?: string;
  emptyHint?: string;
  alt?: string;
}) {
  const [open, setOpen] = useState(false);
  const receipt = useQuery({
    queryKey: ['receipt', bucket, path],
    queryFn: () => receiptUrl(path, bucket),
    staleTime: 5 * 60_000,
    retry: 0,
  });

  useEffect(() => {
    if (!open) return;
    const onKey = (event: KeyboardEvent) => {
      if (event.key === 'Escape') setOpen(false);
    };
    window.addEventListener('keydown', onKey);
    return () => window.removeEventListener('keydown', onKey);
  }, [open]);

  if (receipt.isPending) {
    return <Skeleton className="h-48 w-full max-w-md rounded-xl" />;
  }

  if (receipt.data?.status === 'none') {
    return (
      <div className="rounded-xl border border-dashed border-hairline px-4 py-6 text-center">
        <p className="text-[13px] text-fg-secondary">{emptyText}</p>
        <p className="mt-1 text-[11px] text-fg-dim">{emptyHint}</p>
      </div>
    );
  }

  if (receipt.data?.status === 'failed') {
    return (
      <div className="rounded-xl border border-red/40 bg-red/[0.07] px-4 py-3">
        <p className="eyebrow text-[10px] text-red">Receipt unavailable</p>
        <p className="mt-1.5 text-[13px] leading-relaxed text-fg-secondary">{receipt.data.message}</p>
        <Button size="sm" variant="secondary" className="mt-3" onClick={() => void receipt.refetch()}>
          Try again
        </Button>
      </div>
    );
  }

  if (!receipt.data) return null;

  if (!receipt.data.isImage) {
    return (
      <div className="rounded-xl border border-hairline bg-white/[0.02] px-4 py-4">
        <p className="text-[13px] text-fg-secondary">The receipt is a document, not an image, so it cannot be shown inline.</p>
        <a href={receipt.data.url} target="_blank" rel="noreferrer" className="mt-3 inline-block">
          <Button size="sm" variant="secondary">
            Open the receipt
            <Icon name="chevron-right" size={14} />
          </Button>
        </a>
      </div>
    );
  }

  return (
    <>
      <button
        type="button"
        onClick={() => setOpen(true)}
        className="group relative inline-block max-w-full overflow-hidden rounded-xl border border-hairline bg-black/40"
        aria-label="Open the receipt full size"
      >
        <img
          src={receipt.data.url}
          alt={alt}
          className="block max-h-[26rem] max-w-full object-contain"
          loading="lazy"
        />
        <span className="absolute bottom-2 right-2 rounded-md bg-black/70 px-2 py-1 text-[11px] font-semibold text-fg opacity-0 transition-opacity group-hover:opacity-100">
          Click to enlarge
        </span>
      </button>

      {open ? (
        <div
          className="fixed inset-0 z-50 flex items-center justify-center bg-black/85 p-4"
          role="dialog"
          aria-modal="true"
          onClick={() => setOpen(false)}
        >
          <div className="max-h-full w-full max-w-4xl" onClick={(event) => event.stopPropagation()}>
            <div className="mb-2 flex items-center justify-between gap-3 rounded-xl bg-black/70 px-3 py-2">
              <p className="break-all text-xs text-fg-secondary">{receipt.data.objectPath}</p>
              <div className="flex items-center gap-2">
                <a href={receipt.data.url} target="_blank" rel="noreferrer">
                  <Button size="sm" variant="secondary">
                    Open in a new tab
                  </Button>
                </a>
                <button
                  type="button"
                  onClick={() => setOpen(false)}
                  aria-label="Close"
                  className="rounded-lg p-2 text-fg-secondary hover:text-fg"
                >
                  <Icon name="close" size={18} />
                </button>
              </div>
            </div>
            <img
              src={receipt.data.url}
              alt={`${alt}, full size`}
              className="max-h-[80vh] w-full rounded-xl border border-hairline-strong object-contain"
            />
            <p className="mt-2 text-[11px] text-fg-dim">
              The link is short lived. If it has expired, close this and open the receipt again.
            </p>
          </div>
        </div>
      ) : null}
    </>
  );
}
