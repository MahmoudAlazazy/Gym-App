import type { ReactNode } from 'react';
import { Icon, type IconName } from './Icon';

interface EmptyStateProps {
  title: string;
  body: string;
  action?: ReactNode;
  icon?: IconName;
}

/** Nothing to show, said plainly: a surface, a red mark, what to do next. */
export function EmptyState({ title, body, action, icon = 'clipboard' }: EmptyStateProps) {
  return (
    <div className="surface-raised rounded-card px-6 py-10 text-center">
      <span className="monogram mx-auto h-12 w-12">
        <Icon name={icon} size={19} />
      </span>
      <p className="display-title mt-4 text-[24px] text-fg">{title}</p>
      <p className="mx-auto mt-2 max-w-md text-[13px] leading-relaxed text-fg-secondary">{body}</p>
      {action ? <div className="mt-5 flex justify-center">{action}</div> : null}
    </div>
  );
}
