import { useEffect, useState } from 'react';
import { UndoToast, type UndoOffer } from '../ui/UndoToast';

/**
 * One bar at a time, from anywhere.
 *
 * A screen that changes something offers the reversal here instead of holding it
 * in its own state: the bar belongs to the console, not to the screen, and it
 * has to survive the screen resetting its selection the moment the write lands.
 */
let present: ((offer: UndoOffer | null) => void) | null = null;

/** Show the bar for a write that just landed. */
export function offerUndo(offer: UndoOffer): void {
  present?.(offer);
}

/** The bar itself, mounted once in the shell. */
export function UndoHost() {
  const [offer, setOffer] = useState<UndoOffer | null>(null);

  useEffect(() => {
    present = setOffer;
    return () => {
      present = null;
    };
  }, []);

  if (!offer) return null;
  return <UndoToast offer={offer} onDismiss={() => setOffer(null)} />;
}
