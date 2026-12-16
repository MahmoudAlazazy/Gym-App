import { useId } from 'react';
import { formatCents } from '../../domain/money';
import { counted } from '../../lib/arabic';
import { formatMonth, formatMonthName } from '../../domain/money';
import { useLocale } from '../../lib/locale';
import { t, tt } from '../../lib/copy';

interface Point {
  month: string;
  grossCents: number;
  currency: string;
  paymentCount: number;
}

// Wide on purpose: the drawing fills its card instead of letterboxing in it.
const W = 960;
const H = 190;
const PAD = { top: 18, right: 24, bottom: 26, left: 24 };

/**
 * Gross revenue by month as an area that draws itself: the line is a dash-offset
 * animation, the fill is wiped in behind it, and the points fade in after. It is
 * plain SVG, so nothing extra is downloaded and it scales with the container.
 */
export function RevenueChart({ rows }: { rows: Point[] }) {
  const { locale } = useLocale();
  const gradientId = useId().replace(/[:]/g, '');
  const ordered = [...rows].sort((a, b) => a.month.localeCompare(b.month));
  const max = Math.max(1, ...ordered.map((row) => row.grossCents));
  const innerW = W - PAD.left - PAD.right;
  const innerH = H - PAD.top - PAD.bottom;

  // Right to left like the rest of the console: the oldest month sits on the
  // right, the newest on the left, so both charts run the same way.
  const span = (index: number) => (ordered.length === 1 ? innerW / 2 : (index / (ordered.length - 1)) * innerW);
  const x = (index: number) => (locale === 'ar' ? PAD.left + innerW - span(index) : PAD.left + span(index));
  const y = (value: number) => PAD.top + innerH - (value / max) * innerH;

  const line = ordered.map((row, index) => `${index === 0 ? 'M' : 'L'}${x(index).toFixed(1)},${y(row.grossCents).toFixed(1)}`).join(' ');
  const area = `${line} L${x(ordered.length - 1).toFixed(1)},${(PAD.top + innerH).toFixed(1)} L${x(0).toFixed(1)},${(PAD.top + innerH).toFixed(1)} Z`;
  const currency = ordered[ordered.length - 1]?.currency ?? 'EGP';

  // One month is a single point, and an area needs two points to have any width:
  // the card states that month's total instead of drawing a dot on an empty grid.
  if (ordered.length === 1) {
    const only = ordered[0];
    return (
      <div className="mt-3 rounded-[20px] border border-hairline bg-surface px-4 py-4">
        <div className="flex items-baseline justify-between px-1">
          <p className="text-[11px] text-fg-dim">{t('الإجمالي قبل العمولة، الدفعات المدفوعة')}</p>
          <p className="text-[11px] text-fg-dim">
            {t('الأعلى')}{' '}<span className="num text-fg-secondary">{formatCents(max, currency)}</span>
          </p>
        </div>
        <div className="mt-4 rounded-2xl border border-hairline bg-surface-2 px-4 py-6 text-center">
          <p className="num text-[26px] text-fg">{formatCents(only.grossCents, only.currency)}</p>
          <p className="mt-1 text-[12px] text-fg-dim">{formatMonthName(only.month)}</p>
          <p className="mt-3 text-[12px] text-fg-secondary">{tt`شهر واحد مسجّل حتى الآن، فلا يوجد خط يُرسم بعد.`}</p>
        </div>
      </div>
    );
  }

  return (
    <div className="mt-3 rounded-[20px] border border-hairline bg-surface px-4 py-4">
      <div className="flex items-baseline justify-between px-1">
        <p className="text-[11px] text-fg-dim">{t('الإجمالي قبل العمولة، الدفعات المدفوعة')}</p>
        <p className="text-[11px] text-fg-dim">
          {' '}{t('الأعلى')}{' '}<span className="num text-fg-secondary">{formatCents(max, currency)}</span>
        </p>
      </div>

      <svg viewBox={`0 0 ${W} ${H}`} className="mt-2 h-48 w-full" role="img" aria-label={t('الإجمالي الشهري قبل العمولة')}>
        <defs>
          <linearGradient id={`area-${gradientId}`} x1="0" y1="0" x2="0" y2="1">
            <stop offset="0%" stopColor="#e6171f" stopOpacity="0.42" />
            <stop offset="100%" stopColor="#e6171f" stopOpacity="0" />
          </linearGradient>
        </defs>

        {[0.25, 0.5, 0.75, 1].map((fraction) => (
          <line
            key={fraction}
            x1={PAD.left}
            x2={W - PAD.right}
            y1={PAD.top + innerH * fraction}
            y2={PAD.top + innerH * fraction}
            stroke="rgba(255,255,255,0.06)"
            strokeWidth="1"
          />
        ))}

        <path d={area} fill={`url(#area-${gradientId})`} style={{ animation: `${locale === 'ar' ? 'wipe' : 'wipe-ltr'} 900ms var(--ease-out-soft) 180ms both` }} />

        <path
          d={line}
          fill="none"
          stroke="#e6171f"
          strokeWidth="2.25"
          strokeLinecap="round"
          strokeLinejoin="round"
          style={{
            strokeDasharray: 2400,
            ['--dash' as string]: '2400',
            animation: 'draw 1100ms var(--ease-out-soft) both',
          }}
        />

        {ordered.map((row, index) => (
          <g key={row.month}>
            <circle
              cx={x(index)}
              cy={y(row.grossCents)}
              r="3.5"
              fill="#050505"
              stroke="#e6171f"
              strokeWidth="2"
              style={{ animation: 'fade 400ms var(--ease-out-soft) both', animationDelay: `${600 + index * 60}ms` }}
            >
              <title>{tt`${formatMonth(row.month)}: ${formatCents(row.grossCents, row.currency)} على ${counted(row.paymentCount, 'payment')} مدفوعة`}</title>
            </circle>
          </g>
        ))}

        {ordered.map((row, index) => (
          <text
            key={`label-${row.month}`}
            x={x(index)}
            y={H - 6}
            textAnchor="middle"
            className="fill-[#6e6e70] text-[10px]"
            style={{ animation: 'fade 400ms var(--ease-out-soft) both', animationDelay: `${600 + index * 60}ms` }}
          >
            {formatMonthName(row.month)}
          </text>
        ))}
      </svg>
    </div>
  );
}
