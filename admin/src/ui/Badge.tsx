import type { ReactNode } from 'react';
import { cn } from '../lib/cn';

type Tone = 'neutral' | 'red' | 'green' | 'gold';

const TONES: Record<Tone, string> = {
  neutral: 'border-hairline bg-white/[0.04] text-fg-secondary',
  red: 'border-red/40 bg-red/10 text-red',
  green: 'border-green/40 bg-green/10 text-green',
  gold: 'border-gold/40 bg-gold/10 text-gold',
};

export function Badge({ tone = 'neutral', children }: { tone?: Tone; children: ReactNode }) {
  return (
    <span className={cn('inline-flex items-center rounded-full border px-2.5 py-1 text-[11px] font-semibold', TONES[tone])}>
      {children}
    </span>
  );
}
