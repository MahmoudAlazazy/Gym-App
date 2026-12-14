import type { ReactNode } from 'react';

interface ScreenHeaderProps {
  eyebrow: string;
  title: string;
  subtitle?: ReactNode;
  actions?: ReactNode;
}

export function ScreenHeader({ eyebrow, title, subtitle, actions }: ScreenHeaderProps) {
  return (
    <header className="flex flex-wrap items-end justify-between gap-4">
      <div>
        <p className="eyebrow text-red">{eyebrow}</p>
        <h1 className="display-title mt-1.5 text-[42px] text-fg">{title}</h1>
        {subtitle ? <div className="mt-2 text-[13px] text-fg-secondary">{subtitle}</div> : null}
      </div>
      {actions ? <div className="flex items-center gap-2">{actions}</div> : null}
    </header>
  );
}
