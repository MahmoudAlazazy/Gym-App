import type { ReactNode } from 'react';
import { Card } from './Card';
import { CountUp } from './CountUp';
import { Skeleton } from './Skeleton';
import { cn } from '../lib/cn';

interface StatCardProps {
  label: string;
  value: ReactNode;
  hint?: ReactNode;
  tone?: 'default' | 'muted';
  /** When the value is a number, it counts up to it instead of appearing. */
  format?: (value: number) => string;
}

/** One figure on a surface: a label, the number, and where it came from. */
export function StatCard({ label, value, hint, tone = 'default', format }: StatCardProps) {
  const rendered = typeof value === 'number' ? <CountUp value={value} format={format} /> : value;

  return (
    <Card className="lift px-5 py-4">
      <p className="label text-fg-secondary">{label}</p>
      <p className={cn('mt-2.5 stat-value', tone === 'muted' ? 'text-lg font-semibold text-fg-dim' : 'text-fg')}>{rendered}</p>
      {hint ? <p className="mt-1.5 text-[11px] leading-relaxed text-fg-dim">{hint}</p> : null}
    </Card>
  );
}

export function StatCardSkeleton() {
  return (
    <Card className="px-5 py-4">
      <Skeleton className="h-2.5 w-20" />
      <Skeleton className="mt-3 h-8 w-16" />
      <Skeleton className="mt-2 h-2 w-24" />
    </Card>
  );
}
