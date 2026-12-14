import type { HTMLAttributes, ReactNode } from 'react';
import { cn } from '../lib/cn';

interface CardProps extends HTMLAttributes<HTMLDivElement> {
  children: ReactNode;
}

export function Card({ className, children, ...rest }: CardProps) {
  return (
    <div className={cn('rounded-[20px] border border-hairline bg-surface', className)} {...rest}>
      {children}
    </div>
  );
}

export function CardHeader({ label, action }: { label: string; action?: ReactNode }) {
  return (
    <div className="flex items-center justify-between gap-3 px-5 pt-5">
      <span className="eyebrow">{label}</span>
      {action}
    </div>
  );
}
