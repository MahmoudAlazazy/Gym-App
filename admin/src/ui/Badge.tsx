import type { ReactNode } from 'react';
import { cn } from '../lib/cn';

type Tone = 'neutral' | 'red' | 'green' | 'gold';

const TONES: Record<Tone, string> = {
  neutral: 'border-hairline-strong bg-white/[0.05] text-fg-secondary',
  red: 'border-red/35 bg-red/[0.12] text-red',
  green: 'border-green/35 bg-green/[0.12] text-green',
  gold: 'border-gold/35 bg-gold/[0.12] text-gold',
};

/** The status pill. One shape for every state in the console. */
export function Badge({ tone = 'neutral', children }: { tone?: Tone; children: ReactNode }) {
  return (
    <span
      className={cn(
        'inline-flex shrink-0 items-center rounded-full border px-2.5 py-[3px] text-[11px] font-semibold',
        TONES[tone],
      )}
    >
      {children}
    </span>
  );
}
