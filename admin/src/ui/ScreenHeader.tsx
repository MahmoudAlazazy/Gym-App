import type { ReactNode } from 'react';

interface ScreenHeaderProps {
  eyebrow: string;
  title: string;
  subtitle?: ReactNode;
  actions?: ReactNode;
  /** The short red rule under the heading. On everywhere except inside a pane. */
  rule?: boolean;
}

/** The page header: red uppercase eyebrow, display title, short red rule. */
export function ScreenHeader({ eyebrow, title, subtitle, actions, rule = true }: ScreenHeaderProps) {
  return (
    <header className="flex flex-wrap items-end justify-between gap-4">
      <div>
        <p className="label text-red">{eyebrow}</p>
        <h1 className="display-title mt-2 text-[42px] text-fg">{title}</h1>
        {rule ? <span aria-hidden className="rule-red mt-3" /> : null}
        {subtitle ? <div className="mt-3 max-w-3xl text-[13px] leading-relaxed text-fg-secondary">{subtitle}</div> : null}
      </div>
      {actions ? <div className="flex items-center gap-2">{actions}</div> : null}
    </header>
  );
}
