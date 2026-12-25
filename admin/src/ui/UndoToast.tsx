import { useEffect, useRef, useState } from 'react';
import { createPortal } from 'react-dom';
import { Button } from './Button';
import { Icon } from './Icon';
import { t, tt } from '../lib/copy';

/**
 * The ten seconds after a decision that changed someone's account.
 *
 * The seven writes this console makes are confirmed first, but a confirmation
 * answers the wrong question: it asks whether he is sure before he has seen what
 * happened. This is the other half - a bar that says what just changed, counts
 * the seconds the reversal is still possible, and does it if he taps.
 *
 * It carries no new decision of its own: the undo calls the same API the action
 * came from, in the other direction, and says so when a reversal does not exist
 * rather than pretending.
 */
export interface UndoOffer {
  /** What just happened, in the console's own words. */
  message: string;
  /** The reversal, or null when the action has no honest way back. */
  onUndo: (() => Promise<void>) | null;
  /** What to say when there is no reversal: the truth about the record. */
  noUndoReason?: string;
}

const SECONDS = 10;

export function UndoToast({ offer, onDismiss }: { offer: UndoOffer; onDismiss: () => void }) {
  const [left, setLeft] = useState(SECONDS);
  const [busy, setBusy] = useState(false);
  const [done, setDone] = useState(false);
  const timer = useRef<ReturnType<typeof setInterval> | null>(null);

  useEffect(() => {
    timer.current = setInterval(() => setLeft((value) => value - 1), 1000);
    return () => {
      if (timer.current) clearInterval(timer.current);
    };
  }, []);

  useEffect(() => {
    if (left <= 0 && !busy) onDismiss();
  }, [left, busy, onDismiss]);

  const undo = async () => {
    if (!offer.onUndo) return;
    setBusy(true);
    try {
      await offer.onUndo();
      setDone(true);
      setTimeout(onDismiss, 1200);
    } finally {
      setBusy(false);
    }
  };

  // Portalled to the body: the page it sits over animates with a transform, and a
  // transformed ancestor would anchor a fixed bar to the page instead of the
  // screen, so it would scroll away from the corner it belongs in.
  return createPortal(
    <div className="undo-toast" role="status">
      <div className="flex items-start gap-3">
        <span className="mt-0.5 grid size-6 shrink-0 place-items-center rounded-full bg-white/[0.06]">
          <Icon name="check" size={14} className="text-fg-secondary" />
        </span>
        <div className="min-w-0">
          <p className="text-[13px] font-semibold text-fg">{done ? t('تم الرجوع عن الإجراء') : offer.message}</p>
          <p className="mt-0.5 text-[11.5px] leading-relaxed text-fg-dim">
            {done
              ? t('الحالة رجعت زي ما كانت قبل الإجراء.')
              : offer.onUndo
                ? tt`الرجوع متاح ${left} ثانية`
                : (offer.noUndoReason ?? t('الإجراء ده مفيش رجوع فيه.'))}
          </p>
        </div>
        {offer.onUndo && !done ? (
          <Button variant="secondary" onClick={() => void undo()} disabled={busy}>
            {busy ? t('بيرجع…') : t('رجّع')}
          </Button>
        ) : null}
        <button type="button" onClick={onDismiss} aria-label={t('إغلاق')} className="ms-1 p-1 text-fg-dim hover:text-fg">
          <Icon name="close" size={14} />
        </button>
      </div>
      {offer.onUndo && !done ? (
        <div className="mt-2.5 h-[2px] w-full overflow-hidden rounded-full bg-white/[0.07]">
          <div className="h-full bg-red transition-[width] duration-1000 ease-linear" style={{ width: `${(left / SECONDS) * 100}%` }} />
        </div>
      ) : null}
    </div>,
    document.body,
  );
}
