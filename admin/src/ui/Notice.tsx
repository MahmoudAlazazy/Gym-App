import type { ReactNode } from 'react';
import { cn } from '../lib/cn';

type Tone = 'info' | 'warn' | 'error';

const TONES: Record<Tone, string> = {
  info: 'border-hairline bg-white/[0.03]',
  warn: 'border-gold/40 bg-gold/[0.06]',
  error: 'border-red/40 bg-red/[0.07]',
};

const LABELS: Record<Tone, string> = { info: 'Note', warn: 'Check this', error: 'Blocked' };

export function Notice({ tone = 'info', title, children }: { tone?: Tone; title?: string; children: ReactNode }) {
  return (
    <div className={cn('rounded-[16px] border px-4 py-3', TONES[tone])}>
      <p className={cn('eyebrow text-[10px]', tone === 'warn' ? 'text-gold' : tone === 'error' ? 'text-red' : 'text-fg-secondary')}>
        {title ?? LABELS[tone]}
      </p>
      <div className="mt-1.5 text-[13px] leading-relaxed text-fg-secondary">{children}</div>
    </div>
  );
}
