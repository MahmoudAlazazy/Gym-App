import type { ReactNode } from 'react';

interface ScreenHeaderProps {
  eyebrow: string;
  title: string;
  /** The picture that belongs to the person or thing this screen is about. */
  avatar?: ReactNode;
  subtitle?: ReactNode;
  actions?: ReactNode;
  /** The short red rule under the heading. On everywhere except inside a pane. */
  rule?: boolean;
}

/** The page header: red uppercase eyebrow, display title, short red rule. */
export function ScreenHeader({ eyebrow, title, avatar, subtitle, actions, rule = true }: ScreenHeaderProps) {
  return (
    <header className="flex flex-wrap items-end justify-between gap-4">
      <div className="flex items-end gap-4">
        {avatar ?? null}
        <div>
          <p className="label text-red">{eyebrow}</p>
          {/* One line on a desktop, and never a word cut in half: Arabic was
              breaking "إعدادات المنصة" mid-word, leaving a single letter alone
              under the title. */}
          <h1 className="display-title mt-2 text-[42px] text-fg [overflow-wrap:normal] [word-break:keep-all] md:whitespace-nowrap">
            {title}
          </h1>
          {rule ? <span aria-hidden className="rule-red mt-3" /> : null}
          {subtitle ? <div className="mt-3 max-w-3xl text-[13px] leading-relaxed text-fg-secondary">{subtitle}</div> : null}
        </div>
      </div>
      {actions ? <div className="flex items-center gap-2">{actions}</div> : null}
    </header>
  );
}
