import { Icon } from './Icon';

interface PaginationProps {
  page: number;
  pageSize: number;
  total: number;
  onPage: (page: number) => void;
  noun: string;
}

export function Pagination({ page, pageSize, total, onPage, noun }: PaginationProps) {
  const pages = Math.max(1, Math.ceil(total / pageSize));
  const first = total === 0 ? 0 : page * pageSize + 1;
  const last = Math.min(total, (page + 1) * pageSize);

  return (
    <div className="flex items-center justify-between gap-4 pt-1">
      <p className="text-xs text-fg-dim">
        {first}–{last} of {total} {noun}
      </p>
      <div className="flex items-center gap-1">
        <button
          type="button"
          onClick={() => onPage(page - 1)}
          disabled={page <= 0}
          aria-label="Previous page"
          className="rounded-lg border border-hairline p-1.5 text-fg-secondary transition-colors hover:text-fg disabled:opacity-40"
        >
          <Icon name="chevron-left" size={16} />
        </button>
        <span className="px-2 text-xs text-fg-secondary">
          {page + 1} / {pages}
        </span>
        <button
          type="button"
          onClick={() => onPage(page + 1)}
          disabled={page + 1 >= pages}
          aria-label="Next page"
          className="rounded-lg border border-hairline p-1.5 text-fg-secondary transition-colors hover:text-fg disabled:opacity-40"
        >
          <Icon name="chevron-right" size={16} />
        </button>
      </div>
    </div>
  );
}
