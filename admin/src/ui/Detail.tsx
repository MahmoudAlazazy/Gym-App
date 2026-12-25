import type { ReactNode } from 'react';
import { cn } from '../lib/cn';

/**
 * A detail pane's body, in groups.
 *
 * One shape for every fact in the console: a section heading, then rows where
 * the label always sits in the same fixed column and the value always starts at
 * the same x. No row spans the grid, so nothing drifts and nothing is left
 * hanging under a label.
 */
export function DetailSections({ children }: { children: ReactNode }) {
  return <div className="divide-y divide-hairline">{children}</div>;
}

export function DetailSection({ label, aside, children }: { label: string; aside?: ReactNode; children: ReactNode }) {
  return (
    <section className="px-5 py-4">
      <div className="flex items-baseline justify-between gap-3">
        <h3 className="label text-fg-secondary">{label}</h3>
        {aside ? <span className="num text-[10.5px] text-fg-dim">{aside}</span> : null}
      </div>
      <dl className="mt-2.5 space-y-2">{children}</dl>
    </section>
  );
}

export function DetailRow({ label, mono, children }: { label: string; mono?: boolean; children: ReactNode }) {
  return (
    // The label column has a floor and no ceiling: a long label wraps inside it
    // instead of running over the value beside it.
    <div className="grid grid-cols-[minmax(6.5rem,auto)_minmax(0,1fr)] items-start gap-x-4 gap-y-0.5">
      <dt className="label min-w-0 break-words pt-[1px]">{label}</dt>
      <dd className={cn('min-w-0 [overflow-wrap:anywhere] text-[13px] leading-snug text-fg-secondary', mono ? 'num' : '')}>{children}</dd>
    </div>
  );
}

/** A fact the record does not carry. Said plainly, never left blank. */
export function DetailMissing({ children }: { children: ReactNode }) {
  return <span className="text-fg-dim">{children}</span>;
}

/** Specialities and the like: real items, each with its own edge. */
export function DetailPills({ items, empty }: { items: string[]; empty: string }) {
  if (items.length === 0) return <DetailMissing>{empty}</DetailMissing>;
  return (
    <ul className="flex flex-wrap gap-1.5">
      {items.map((item) => (
        <li
          key={item}
          className="rounded-full border border-hairline-strong bg-white/[0.04] px-2.5 py-[3px] text-[11px] font-medium leading-tight text-fg-secondary"
        >
          {item}
        </li>
      ))}
    </ul>
  );
}

/** Certifications and the like: one line each, marked, so a list reads as a list. */
export function DetailItems({ items, empty }: { items: string[]; empty: string }) {
  if (items.length === 0) return <DetailMissing>{empty}</DetailMissing>;
  return (
    <ul className="space-y-1">
      {items.map((item) => (
        <li key={item} className="flex items-baseline gap-2">
          <span aria-hidden className="mt-[5px] h-[3px] w-[3px] shrink-0 rounded-full bg-red/70" />
          <span className="min-w-0">{item}</span>
        </li>
      ))}
    </ul>
  );
}

/** A free-text field that arrived as one string, split into the items it holds. */
export function splitItems(value: string | null): string[] {
  if (!value) return [];
  return value
    .split(/\r?\n|,(?=\s)|;/)
    .map((item) => item.trim())
    .filter(Boolean);
}
