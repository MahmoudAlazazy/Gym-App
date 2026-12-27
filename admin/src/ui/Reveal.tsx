import type { ReactNode } from 'react';
import { cn } from '../lib/cn';

/**
 * A block that rises into place, and optionally numbers its children so they
 * arrive in sequence rather than all at once. Pure CSS: the animation and the
 * reduced-motion override live in index.css.
 */
export function Reveal({
  children,
  index = 0,
  className,
  as: Tag = 'div',
}: {
  children: ReactNode;
  index?: number;
  className?: string;
  as?: 'div' | 'section' | 'li' | 'tr';
}) {
  return (
    <Tag className={cn('reveal', className)} style={{ ['--i' as string]: index }}>
      {children}
    </Tag>
  );
}

/** Wraps a list so its children stagger. Each child gets one more step of delay. */
export function Stagger({ children, className }: { children: ReactNode; className?: string }) {
  return <div className={cn('stagger', className)}>{children}</div>;
}
