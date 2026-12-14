import { useQuery } from '@tanstack/react-query';
import { COACH_DOCS_BUCKET, receiptUrl } from '../../data/receipts';
import { Button } from '../../ui/Button';
import { Icon } from '../../ui/Icon';
import { t } from '../../lib/copy';

/**
 * A stored file as a person can use it: a button that opens the file, never the
 * storage path. The path is what the database holds, not what an admin reads.
 */
export function DocumentLink({
  path,
  bucket = COACH_DOCS_BUCKET,
  label = t('افتح المستند'),
}: {
  path: string | null;
  bucket?: string;
  label?: string;
}) {
  const link = useQuery({
    queryKey: ['document', bucket, path],
    queryFn: () => receiptUrl(path, bucket),
    staleTime: 5 * 60_000,
    retry: 0,
  });

  if (!path) return <span className="text-[11px] text-fg-dim">{t('غير مرفوع')}</span>;
  if (link.isPending) return <span className="text-[11px] text-fg-dim">{t('بيتأكد من المستند…')}</span>;
  if (!link.data || link.data.status === 'none') return <span className="text-[11px] text-fg-dim">{t('غير مرفوع')}</span>;

  // A name on the row with nothing stored under it is the same fact as no name:
  // there is no document to open, and it is not a fault.
  if (link.data.status === 'missing') return <span className="text-[11px] text-fg-dim">{t('لا يوجد ملف مرفوع')}</span>;

  if (link.data.status === 'failed') {
    return (
      <span className="block">
        <Button size="sm" variant="secondary" disabled>
          {label}
        </Button>
        <span className="mt-1 block text-[11px] leading-relaxed text-gold">
          {' '}{t('لم يتم تحميل المستند. هذا عطل في التخزين أو في الصلاحيات، لا ملف مفقود، وقد يزول عند إعادة المحاولة.')}{' '}</span>
      </span>
    );
  }

  const name = fileName(link.data.objectPath);
  return (
    <span className="inline-flex flex-wrap items-center gap-2">
      <a href={link.data.url} target="_blank" rel="noreferrer">
        <Button size="sm" variant="secondary">
          {label}
          <Icon name="chevron-right" size={14} />
        </Button>
      </a>
      {name ? <span className="text-[11px] text-fg-dim">{name}</span> : null}
    </span>
  );
}

/** The stored name, when it is a name a person gave the file rather than a timestamp. */
function fileName(objectPath: string): string | null {
  const base = objectPath.split('/').pop() ?? '';
  if (base === '') return null;
  if (/^\d{9,}\.[a-z0-9]+$/i.test(base)) return null;
  return base;
}
