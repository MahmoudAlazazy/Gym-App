import type { ReactNode } from 'react';
import { Card } from './Card';
import { Skeleton } from './Skeleton';

interface StatCardProps {
  label: string;
  value: ReactNode;
  hint?: ReactNode;
  tone?: 'default' | 'muted';
}

export function StatCard({ label, value, hint, tone = 'default' }: StatCardProps) {
  return (
    <Card className="px-5 py-4">
      <p className="eyebrow text-[10px]">{label}</p>
      <p className={tone === 'muted' ? 'mt-2 text-lg font-semibold text-fg-dim' : 'mt-2 text-2xl font-semibold text-fg'}>{value}</p>
      {hint ? <p className="mt-1 text-[11px] leading-relaxed text-fg-dim">{hint}</p> : null}
    </Card>
  );
}

export function StatCardSkeleton() {
  return (
    <Card className="px-5 py-4">
      <Skeleton className="h-2.5 w-20" />
      <Skeleton className="mt-3 h-7 w-16" />
    </Card>
  );
}
