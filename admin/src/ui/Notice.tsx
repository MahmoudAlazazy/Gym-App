import type { ReactNode } from 'react';
import { cn } from '../lib/cn';
import { t } from '../lib/copy';

type Tone = 'info' | 'warn' | 'error';

const TONES: Record<Tone, string> = { info: 'notice-info', warn: 'notice-warn', error: 'notice-error' };
const LABELS: Record<Tone, string> = {
  get info() {
    return t('ملاحظة');
  },
  get warn() {
    return t('تنبيه');
  },
  get error() {
    return t('خطأ');
  },
};
const LABEL_TONE: Record<Tone, string> = { info: 'text-fg-secondary', warn: 'text-gold', error: 'text-red' };

/** A message that carries information: a surface with a coloured leading edge. */
export function Notice({ tone = 'info', title, children }: { tone?: Tone; title?: string; children: ReactNode }) {
  return (
    <div className={cn('notice', TONES[tone])}>
      <p className={cn('label', LABEL_TONE[tone])}>{title ?? LABELS[tone]}</p>
      <div className="mt-1.5 text-[13px] leading-relaxed text-fg-secondary">{children}</div>
    </div>
  );
}
