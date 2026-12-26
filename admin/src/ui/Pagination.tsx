import { useEffect } from 'react';
import { rangeOfTotal, type CountKind } from '../lib/arabic';
import { Icon } from './Icon';
import { t } from '../lib/copy';
import { useLocale } from '../lib/locale';

interface PaginationProps {
  page: number;
  pageSize: number;
  total: number;
  onPage: (page: number) => void;
  kind: CountKind;
}

export function Pagination({ page, pageSize, total, onPage, kind }: PaginationProps) {
  // "Back" points at where the earlier page is: right in Arabic, left in
  // English. One fixed chevron was correct in one language and backwards in the
  // other, which is what the audit saw on every pager in the console.
  const { locale } = useLocale();
  const back = locale === 'ar' ? 'chevron-right' : 'chevron-left';
  const forward = locale === 'ar' ? 'chevron-left' : 'chevron-right';
  const pages = Math.max(1, Math.ceil(total / pageSize));
  const first = total === 0 ? 0 : page * pageSize + 1;
  const last = Math.min(total, (page + 1) * pageSize);

  // A filter, a search or a shorter list can leave the view on a page that no
  // longer exists: an empty table with a pager pointing past the end. Pull the
  // page back to the last one that has rows.
  useEffect(() => {
    if (page > pages - 1) onPage(pages - 1);
  }, [page, pages, onPage]);

  return (
    <div className="flex items-center justify-between gap-4 pt-1">
      <p className="num text-[11px] text-fg-dim">
        {rangeOfTotal(first, last, total, kind)}
      </p>
      <div className="flex items-center gap-1">
        <button
          type="button"
          onClick={() => onPage(page - 1)}
          disabled={page <= 0}
          aria-label={t(t('الصفحة السابقة'))}
          className="rounded-lg border border-hairline p-1.5 text-fg-secondary transition-colors hover:border-hairline-strong hover:text-fg disabled:opacity-40"
        >
          <Icon name={back} size={16} />
        </button>
        <span dir="ltr" className="num px-2 text-[11px] text-fg-secondary">
          {page + 1} / {pages}
        </span>
        <button
          type="button"
          onClick={() => onPage(page + 1)}
          disabled={page + 1 >= pages}
          aria-label={t(t('الصفحة التالية'))}
          className="rounded-lg border border-hairline p-1.5 text-fg-secondary transition-colors hover:border-hairline-strong hover:text-fg disabled:opacity-40"
        >
          <Icon name={forward} size={16} />
        </button>
      </div>
    </div>
  );
}
