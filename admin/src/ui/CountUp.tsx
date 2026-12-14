import { useEffect, useRef, useState } from 'react';

/** True when the person asked the system to calm motion down. */
function reducedMotion(): boolean {
  if (typeof window === 'undefined' || !window.matchMedia) return false;
  return window.matchMedia('(prefers-reduced-motion: reduce)').matches;
}

const easeOutCubic = (t: number) => 1 - Math.pow(1 - t, 3);

/**
 * A number that travels to its value instead of appearing.
 *
 * It renders the final value immediately when the person prefers reduced
 * motion, and it never runs longer than the duration below. The digits are
 * tabular (see the .num utility), so the line does not jitter on the way up.
 */
export function useCountUp(value: number, durationMs = 700): number {
  const [shown, setShown] = useState(() => (reducedMotion() ? value : 0));
  const frame = useRef<number | null>(null);

  useEffect(() => {
    if (reducedMotion()) {
      setShown(value);
      return;
    }
    const start = performance.now();
    const from = 0;

    const tick = (now: number) => {
      const progress = Math.min(1, (now - start) / durationMs);
      setShown(from + (value - from) * easeOutCubic(progress));
      if (progress < 1) frame.current = requestAnimationFrame(tick);
    };

    frame.current = requestAnimationFrame(tick);
    return () => {
      if (frame.current !== null) cancelAnimationFrame(frame.current);
    };
  }, [value, durationMs]);

  return shown;
}

/**
 * Counts up, then formats. The formatter is called with a rounded value so
 * money never shows a fraction of a piastre mid-flight.
 */
export function CountUp({
  value,
  format,
  durationMs = 700,
}: {
  value: number;
  format?: (value: number) => string;
  durationMs?: number;
}) {
  const shown = useCountUp(value, durationMs);
  const rounded = Math.round(shown);
  return <span className="num">{format ? format(rounded) : String(rounded)}</span>;
}
