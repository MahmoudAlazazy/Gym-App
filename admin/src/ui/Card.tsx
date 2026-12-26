import type { HTMLAttributes, ReactNode } from 'react';
import { cn } from '../lib/cn';

/**
 * The raised surface. There are two levels in this console: the page, and the
 * surfaces on it. Everything that holds content is one of these, so nothing is
 * a flat rectangle with a border on a black page.
 */
interface CardProps extends HTMLAttributes<HTMLDivElement> {
  children: ReactNode;
}

export function Card({ className, children, ...rest }: CardProps) {
  return (
    <div className={cn('surface-raised min-w-0 rounded-card', className)} {...rest}>
      {children}
    </div>
  );
}

/** A card's own heading: a label and at most one action. */
export function CardHeader({ label, action }: { label: string; action?: ReactNode }) {
  return (
    <div className="flex min-w-0 items-center justify-between gap-3 px-5 pt-5">
      {/* The label can shrink and wrap; the count beside it keeps its own width,
          so a long heading on a phone pushes nothing past the card edge. */}
      <span className="label min-w-0 break-words text-fg-secondary">{label}</span>
      {action ? <span className="shrink-0">{action}</span> : null}
    </div>
  );
}
