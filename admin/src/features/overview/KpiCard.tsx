import type { ReactNode } from 'react';
import { Icon, type IconName } from '../../ui/Icon';

/**
 * The three shapes of wave that run along the bottom of a KPI card: the same
 * line drawn with a different rhythm, so three cards in a row do not repeat one
 * shape three times. The path is drawn in a 400×30 box and stretched to the
 * card's width; the stroke keeps its weight because it never scales.
 */
const WAVES: { line: string; opacity: number }[] = [
  {
    line: 'M0,19 C46,7 78,25 122,15 C166,5 196,23 240,13 C284,3 314,21 358,11 C376,7 390,11 400,9',
    opacity: 0.34,
  },
  {
    line: 'M0,21 C44,9 76,27 120,17 C164,7 194,25 238,15 C282,5 312,23 356,13 C376,9 390,13 400,11',
    opacity: 0.26,
  },
  {
    line: 'M0,17 C42,5 74,23 118,13 C162,3 192,21 236,11 C280,3 310,19 354,9 C374,5 390,9 400,7',
    opacity: 0.26,
  },
];

interface KpiCardProps {
  label: string;
  icon: IconName;
  /** The figure, already formatted. A dash when there is nothing to report. */
  value: string;
  /** The unit beside the figure, in the console's language: ج.م, %, and so on. */
  unit?: string;
  /** The one line under the figure: a change, or what is waiting. */
  chip: ReactNode;
  /** Which wave this card draws. */
  wave: 0 | 1 | 2;
}

/**
 * One number the platform cares about, on its own surface: a solid tile, the
 * label, the figure, and the line that qualifies it, with the wave running the
 * full inner width along the bottom edge.
 */
export function KpiCard({ label, icon, value, unit, chip, wave }: KpiCardProps) {
  const shape = WAVES[wave];
  return (
    <section className="surface-raised relative h-32 overflow-hidden rounded-card px-4 py-3.5">
      <div className="relative z-[2] flex items-center gap-2.5">
        <span className="grid size-[34px] shrink-0 place-items-center rounded-[11px] bg-gradient-to-b from-[#ff2a33] to-[#bf0f17] shadow-[0_10px_22px_-12px_rgba(230,23,31,1),inset_0_1px_0_rgba(255,255,255,0.35)]">
          <Icon name={icon} size={17} className="text-[#1a0507]" />
        </span>
        <span className="text-[12px] font-semibold text-[#d2d2d5]">{label}</span>
      </div>

      <div className="num relative z-[2] mt-2 flex items-baseline justify-end gap-1.5" dir="ltr">
        <span className="text-[30px] font-bold leading-none tracking-[-0.6px] text-fg">{value}</span>
        {unit ? <small className="text-[12px] font-semibold text-[#b6b6b9]">{unit}</small> : null}
      </div>

      <div className="absolute bottom-3 left-4 z-[3] inline-flex h-[22px] items-center gap-1 rounded-full border border-[rgba(230,23,31,0.32)] bg-[rgba(230,23,31,0.15)] px-2.5 text-[10px] font-semibold text-[#ff9094]">
        {chip}
      </div>

      <svg
        aria-hidden
        viewBox="0 0 400 30"
        preserveAspectRatio="none"
        className="absolute bottom-0 left-4 h-[30px] w-[calc(100%-2rem)]"
      >
        <defs>
          <linearGradient id={`kpi-wave-${wave}`} x1="0" y1="0" x2="0" y2="1">
            <stop offset="0" stopColor="#e6171f" stopOpacity={shape.opacity} />
            <stop offset="1" stopColor="#e6171f" stopOpacity="0" />
          </linearGradient>
        </defs>
        <path d={`${shape.line} L400,30 L0,30 Z`} fill={`url(#kpi-wave-${wave})`} />
        <path
          d={shape.line}
          fill="none"
          stroke="#ff3b41"
          strokeOpacity="0.6"
          strokeWidth="1.6"
          vectorEffect="non-scaling-stroke"
        />
      </svg>
    </section>
  );
}

/** The card's own shape, held open while the numbers are still on their way. */
export function KpiCardSkeleton() {
  return (
    <div className="surface-raised h-32 animate-pulse rounded-card px-4 py-3.5">
      <div className="flex items-center gap-2.5">
        <span className="size-[34px] rounded-[11px] bg-white/[0.07]" />
        <span className="h-3 w-24 rounded bg-white/[0.07]" />
      </div>
      <div className="mt-4 flex justify-end">
        <span className="h-7 w-24 rounded bg-white/[0.07]" />
      </div>
    </div>
  );
}
