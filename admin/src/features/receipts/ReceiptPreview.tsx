import { useEffect, useState, type ReactNode } from 'react';
import { useQuery } from '@tanstack/react-query';
import { COACH_DOCS_BUCKET, receiptUrl } from '../../data/receipts';
import { Button } from '../../ui/Button';
import { Icon } from '../../ui/Icon';
import { Skeleton } from '../../ui/Skeleton';
import { DocumentCard } from '../../ui/MasterDetail';
import { cn } from '../../lib/cn';
import { t, tt } from '../../lib/copy';

/**
 * The receipt a person transferred money against, shown before the approve and
 * reject buttons because the decision is about this image.
 *
 * One component for both queues: the coach application's verification document
 * in `coach-docs`, and a client's subscription receipt in `receipts`. `compact`
 * is the small fixed card a detail pane has room for; clicking it opens the same
 * full-size view either way.
 */
export function ReceiptPreview({
  path,
  bucket = COACH_DOCS_BUCKET,
  amountLabel = null,
  reference = null,
  alt = t('إيصال التحويل التي رفعه المتقدم'),
  compact = false,
  tall = false,
  frame = false,
  placeholderSize,
}: {
  path: string | null;
  bucket?: string;
  /** What the record says the money was, shown on the placeholder. */
  amountLabel?: string | null;
  /** A reference a person could quote, when the record carries one. */
  reference?: string | null;
  alt?: string;
  compact?: boolean;
  /** In a detail pane, the receipt is what the decision is about: give it room. */
  tall?: boolean;
  /**
   * Draw the framed card and its caption here, because only this component
   * knows whether there is a file to open. A record with no file gets the frame
   * and no "open full size", rather than a caption pointing at nothing.
   */
  frame?: boolean;
  /**
   * How much room the "no file" tile takes. A detail pane that only needs to say
   * there is nothing stored asks for `small`; a pane whose whole decision is the
   * receipt asks for the tall one.
   */
  placeholderSize?: 'small' | 'compact' | 'tall' | 'full';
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

  const withFrame = (node: ReactNode, caption: string | null) =>
    frame ? <DocumentCard label={caption}>{node}</DocumentCard> : <>{node}</>;

  if (receipt.isPending) {
    return withFrame(
      <Skeleton className={cn('rounded-inner', compact ? 'h-44 w-32' : tall ? 'h-[19rem] w-[10.6rem]' : 'h-48 w-full max-w-md')} />,
      null,
    );
  }

  if (receipt.data?.status === 'none' || receipt.data?.status === 'missing') {
    return withFrame(
      <ReceiptPlaceholder
        amountLabel={amountLabel}
        reference={reference}
        size={placeholderSize ?? (compact ? 'compact' : tall ? 'tall' : 'full')}
      />,
      null,
    );
  }

  if (receipt.data?.status === 'failed') {
    return withFrame(
      <div className="rounded-inner border border-red/40 bg-red/[0.07] px-4 py-3">
        <p className="label text-red">{t('الإيصال غير متاح')}</p>
        <p className="mt-1.5 text-[13px] leading-relaxed text-fg-secondary">{receipt.data.message}</p>
        <Button size="sm" variant="secondary" className="mt-3" onClick={() => void receipt.refetch()}>
          {' '}{t('أعد المحاولة')}{' '}</Button>
      </div>,
      null,
    );
  }

  if (!receipt.data) return null;

  const fullSize = open ? (
    <div
      className="fixed inset-0 z-50 flex items-center justify-center bg-black/85 p-4"
      role="dialog"
      aria-modal="true"
      onClick={() => setOpen(false)}
    >
      <div className="max-h-full w-full max-w-4xl" onClick={(event) => event.stopPropagation()}>
        <div className="mb-2 flex items-center justify-between gap-3 rounded-xl bg-black/70 px-3 py-2">
          <p className="text-xs text-fg-secondary">{t('الإيصال، بالحجم الكمل')}</p>
          <div className="flex items-center gap-2">
            <a href={receipt.data.url} target="_blank" rel="noreferrer">
              <Button size="sm" variant="secondary">
                {' '}{t('افتح في تبويب جديد')}{' '}</Button>
            </a>
            <button
              type="button"
              onClick={() => setOpen(false)}
              aria-label={t('إغلاق')}
              className="rounded-lg p-2 text-fg-secondary hover:text-fg"
            >
              <Icon name="close" size={18} />
            </button>
          </div>
        </div>
        <img
          src={receipt.data.url}
          alt={tt`${alt}، بالحجم الكمل`}
          className="max-h-[80vh] w-full rounded-xl border border-hairline-strong object-contain"
        />
        <p className="mt-2 text-[11px] text-fg-dim">
          {' '}{t('الرابط قصير العمر. إذا انتهت صلاحيته، أغلق هذا وافتح الإيصال مرة أخرى.')}{' '}</p>
      </div>
    </div>
  ) : null;

  if (!receipt.data.isImage) {
    return withFrame(
      <div className="rounded-inner border border-hairline bg-white/[0.02] px-4 py-4">
        <p className="text-[13px] text-fg-secondary">{t('الإيصال مستند لا صورة، فلا يمكن عرضه داخل الصفحة.')}</p>
        <a href={receipt.data.url} target="_blank" rel="noreferrer" className="mt-3 inline-block">
          <Button size="sm" variant="secondary">
            {' '}{t('افتح الإيصال')}{' '}<Icon name="chevron-right" size={14} />
          </Button>
        </a>
      </div>,
      null,
    );
  }

  if (compact) {
    return withFrame(
      <>
        <button
          type="button"
          onClick={() => setOpen(true)}
          className="group relative block h-44 w-32 shrink-0 overflow-hidden rounded-xl border border-hairline bg-black/40"
          aria-label={t('افتح الإيصال بالحجم الكمل')}
        >
          <img src={receipt.data.url} alt={alt} className="h-full w-full object-cover object-top" loading="lazy" />
          <span className="absolute inset-x-1.5 bottom-1.5 rounded-md bg-black/75 px-1.5 py-1 text-center text-[10px] font-semibold text-fg opacity-0 transition-opacity group-hover:opacity-100">
            {' '}{t('اضغط للتكبير')}{' '}</span>
        </button>
        {fullSize}
      </>,
      t('افتح بالحجم الكمل'),
    );
  }

  return withFrame(
    <>
      <button
        type="button"
        onClick={() => setOpen(true)}
        className="group relative inline-block max-w-full overflow-hidden rounded-xl border border-hairline bg-black/40"
        aria-label={t('افتح الإيصال بالحجم الكمل')}
      >
        <img
          src={receipt.data.url}
          alt={alt}
          className={cn('block w-auto max-w-full object-contain', tall ? 'max-h-[19rem]' : 'max-h-60')}
          loading="lazy"
        />
        <span className="absolute bottom-2 end-2 rounded-md bg-black/70 px-2 py-1 text-[11px] font-semibold text-fg opacity-0 transition-opacity group-hover:opacity-100">
          {' '}{t('اضغط للتكبير')}{' '}</span>
      </button>
      {fullSize}
    </>,
    t('افتح بالحجم الكمل'),
  );
}

/**
 * A record with no file behind it. Same frame as a receipt, no red and no
 * retry: nothing went wrong, there is simply nothing stored, and saying so is
 * the honest state. The amount still comes from the record, not the picture.
 */
function ReceiptPlaceholder({
  amountLabel,
  reference,
  size,
}: {
  amountLabel: string | null;
  reference: string | null;
  size: 'small' | 'compact' | 'tall' | 'full';
}) {
  return (
    <div
      className={cn(
        'flex flex-col justify-between rounded-inner border border-hairline bg-white/[0.022]',
        size === 'small'
          ? 'h-[5.5rem] w-44 p-2.5'
          : size === 'compact'
            ? 'h-44 w-32 p-2.5'
            : size === 'tall'
              ? 'h-[19rem] w-[10.6rem] p-3'
              : 'h-60 w-full max-w-sm p-4',
      )}
    >
      <span className="label">{t('لا يوجد ملف')}</span>
      <div className="min-w-0">
        {amountLabel ? <p className="num truncate text-[13px] font-semibold text-fg-secondary">{amountLabel}</p> : null}
        {reference ? <p className="num mt-0.5 truncate text-[10px] text-fg-dim">{reference}</p> : null}
      </div>
      <p className="text-[10px] leading-snug text-fg-dim">{t('لا يوجد ملف مرفوع على السجل ده.')}</p>
    </div>
  );
}
