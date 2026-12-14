import type { ReactNode } from 'react';
import { Icon, type IconName } from './Icon';
import { cn } from '../lib/cn';

/**
 * The review layout: a queue on the left, the selected item on the right, both
 * panes the same height so the selection never moves the page.
 */
export function MasterDetail({ list, detail }: { list: ReactNode; detail: ReactNode }) {
  return (
    <div className="grid gap-4 lg:grid-cols-[minmax(0,23rem)_1fr] lg:items-stretch">
      <section className="surface-raised rounded-card flex min-h-[30rem] flex-col overflow-hidden lg:h-[calc(100vh-13rem)]">{list}</section>
      <section className="surface-raised rounded-card flex min-h-[30rem] flex-col overflow-hidden lg:h-[calc(100vh-13rem)]">{detail}</section>
    </div>
  );
}

/** One dense row of a queue: name, one line of context, a status, and a date. */
export function QueueRow({
  selected,
  onSelect,
  title,
  subtitle,
  status,
  meta,
  className,
}: {
  selected: boolean;
  onSelect: () => void;
  title: string;
  subtitle?: string;
  status?: ReactNode;
  meta?: ReactNode;
  className?: string;
}) {
  return (
    <div
      role="option"
      aria-selected={selected}
      tabIndex={-1}
      onClick={onSelect}
      onKeyDown={(event) => {
        if (event.key === 'Enter' || event.key === ' ') {
          event.preventDefault();
          onSelect();
        }
      }}
      className={cn(
        'relative mb-1 cursor-pointer rounded-inner px-3 py-2.5 ps-3.5',
        'transition-[background-color,box-shadow] duration-200 ease-[cubic-bezier(0.22,0.61,0.36,1)]',
        selected ? 'row-selected' : 'hover:bg-white/[0.035]',
        className,
      )}
    >
      <span
        aria-hidden
        className={cn(
          'absolute bottom-2.5 start-0 top-2.5 w-[2px] rounded-full bg-red transition-opacity duration-200',
          selected ? 'opacity-100' : 'opacity-0',
        )}
      />
      <div className="flex items-start justify-between gap-2">
        <p className={cn('min-w-0 truncate text-[13px] tracking-[-0.01em]', selected ? 'font-semibold text-fg' : 'font-medium text-fg/90')}>
          {title}
        </p>
        {status}
      </div>
      {subtitle ? <p className="mt-0.5 truncate text-[11px] text-fg-dim">{subtitle}</p> : null}
      {meta ? <div className="num mt-1 flex items-center gap-1.5 text-[11px] text-fg-dim">{meta}</div> : null}
    </div>
  );
}

/** The right pane before anything is picked: it says what to do, not that it is empty. */
export function DetailEmpty({ title, body, icon = 'clipboard' }: { title: string; body: string; icon?: IconName }) {
  return (
    <div className="pane-enter flex flex-1 items-center justify-center p-8">
      <div className="max-w-sm">
        <span className="monogram h-12 w-12">
          <Icon name={icon} size={19} />
        </span>
        <p className="display-title mt-4 text-[24px] text-fg">{title}</p>
        <p className="mt-2 text-[12.5px] leading-relaxed text-fg-secondary">{body}</p>
      </div>
    </div>
  );
}

/** The band a detail pane opens with: initials, name, status, one quiet line. */
export function IdentityBand({
  initials,
  name,
  status,
  line,
}: {
  initials: string;
  name: string;
  status?: ReactNode;
  line: ReactNode;
}) {
  return (
    <div className="flex items-start gap-4 border-b border-hairline px-5 py-5">
      <span aria-hidden className="monogram h-[52px] w-[52px] text-[21px]">
        {initials}
      </span>
      <div className="min-w-0 flex-1">
        <div className="flex flex-wrap items-center gap-x-3 gap-y-1.5">
          <h2 className="display-title text-[27px] leading-none text-fg">{name}</h2>
          {status}
        </div>
        <div className="num mt-2 text-[11.5px] text-fg-dim">{line}</div>
      </div>
    </div>
  );
}

/**
 * The footer band a decision lives in, pinned to the bottom of the pane. It is a
 * sibling of the scrolling body, not an overlay, and it carries the card's own
 * background so nothing reads as sliding under it.
 */
export function ActionBar({ children, className }: { children: ReactNode; className?: string }) {
  return <div className={cn('band shrink-0 bg-surface-card px-5 py-4', className)}>{children}</div>;
}

/** A document a decision is about, framed, with the way to open it full size. */
export function DocumentCard({ label, children }: { label?: string | null; children: ReactNode }) {
  return (
    <figure className="frame-doc w-fit p-2">
      {children}
      {label ? (
        <figcaption className="mt-2 flex items-center gap-1.5 px-1 pb-0.5">
          <Icon name="search" size={11} />
          <span className="label">{label}</span>
        </figcaption>
      ) : null}
    </figure>
  );
}
