import { useEffect, type ReactNode } from 'react';
import { Button } from './Button';
import { Icon } from './Icon';
import { cn } from '../lib/cn';
import { t } from '../lib/copy';

export interface ConfirmFact {
  label: string;
  value: ReactNode;
}

export interface ConfirmDialogProps {
  open: boolean;
  title: string;
  /** The one sentence that says what pressing the button actually does. */
  body: ReactNode;
  /** The facts the decision rests on: the person, the amount, the effect. */
  facts?: ConfirmFact[];
  /** What cannot be undone, in the dialog's own words, when that is true. */
  warning?: string | null;
  confirmLabel: string;
  cancelLabel?: string;
  tone?: 'danger' | 'primary';
  busy?: boolean;
  onConfirm: () => void;
  onClose: () => void;
}

/**
 * The second press before a write that cannot be taken back.
 *
 * Seven writes in this console change money or access in one tap: accepting a
 * receipt activates a subscription and books a payment, approving an
 * application promotes an account and mails a stranger, suspending a client
 * locks him out. The People screen already asked twice and every other screen
 * did not, which is the whole finding: the standard existed and was not
 * applied. This is that standard, in one place, so the wording of "what this
 * does" cannot drift screen by screen.
 *
 * It is a dialog and not a page: the person keeps the row, the amount and the
 * receipt in view behind it, and cancelling costs one key.
 */
export function ConfirmDialog({
  open,
  title,
  body,
  facts,
  warning,
  confirmLabel,
  cancelLabel,
  tone = 'danger',
  busy = false,
  onConfirm,
  onClose,
}: ConfirmDialogProps) {
  // Escape is the way out that costs nothing. The cancel button takes focus on
  // open, so a stray Enter does not confirm a decision.
  useEffect(() => {
    if (!open) return;
    const onKey = (event: KeyboardEvent) => {
      if (event.key === 'Escape' && !busy) onClose();
    };
    window.addEventListener('keydown', onKey);
    return () => window.removeEventListener('keydown', onKey);
  }, [open, busy, onClose]);

  if (!open) return null;

  return (
    <div
      className="fixed inset-0 z-50 flex items-center justify-center p-4"
      role="presentation"
      onMouseDown={(event) => {
        if (event.target === event.currentTarget && !busy) onClose();
      }}
    >
      <div aria-hidden className="absolute inset-0 bg-ink/80 backdrop-blur-[2px]" />

      <div
        role="dialog"
        aria-modal="true"
        aria-labelledby="confirm-title"
        aria-describedby="confirm-body"
        className="relative w-full max-w-md overflow-hidden rounded-card border border-hairline-strong bg-surface-card shadow-lift"
      >
        <div className="flex items-start gap-3 border-b border-hairline px-5 py-4">
          <span
            aria-hidden
            className={cn(
              'mt-0.5 grid h-8 w-8 shrink-0 place-items-center rounded-full',
              tone === 'danger' ? 'bg-red/15 text-red' : 'bg-white/[0.06] text-fg',
            )}
          >
            <Icon name={tone === 'danger' ? 'alert' : 'check'} size={16} />
          </span>
          <div className="min-w-0">
            <p id="confirm-title" className="text-[15px] font-semibold leading-snug text-fg">
              {title}
            </p>
            <p id="confirm-body" className="mt-1 text-[12.5px] leading-relaxed text-fg-secondary">
              {body}
            </p>
          </div>
        </div>

        {facts && facts.length > 0 ? (
          <dl className="divide-y divide-hairline px-5">
            {facts.map((fact) => (
              <div key={fact.label} className="flex items-baseline justify-between gap-4 py-2.5">
                <dt className="text-[11px] uppercase tracking-[0.12em] text-fg-dim">{fact.label}</dt>
                <dd className="min-w-0 truncate text-end text-[13px] font-semibold text-fg">{fact.value}</dd>
              </div>
            ))}
          </dl>
        ) : null}

        {warning ? (
          <p className="mx-5 mt-3 rounded-inner border border-red/30 bg-red/[0.07] px-3 py-2 text-[11.5px] leading-relaxed text-red">
            {warning}
          </p>
        ) : null}

        <div className="flex flex-wrap items-center justify-end gap-2 px-5 py-4">
          <Button variant="secondary" size="sm" onClick={onClose} disabled={busy} autoFocus>
            {cancelLabel ?? t('إلغاء')}
          </Button>
          <Button size="sm" loading={busy} onClick={onConfirm}>
            {confirmLabel}
          </Button>
        </div>
      </div>
    </div>
  );
}
