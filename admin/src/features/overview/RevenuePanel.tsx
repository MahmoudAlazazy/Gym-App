import { useId, useState } from 'react';
import type { MonthPoint } from '../../data/overview';
import { formatCents, formatMonthName } from '../../domain/money';
import { counted } from '../../lib/arabic';
import { t, tt } from '../../lib/copy';
import { cn } from '../../lib/cn';
import { Icon } from '../../ui/Icon';

/** The chart's own box. The drawing stretches to the card; the stroke does not. */
const W = 700;
const H = 150;
/** Room at both ends so the first and last point are never half outside the plot. */
const INSET = 14;

type Range = 'years' | 'months';

interface Series {
  label: string;
  cents: number;
  payments: number;
}

/**
 * A round ceiling above the highest month, so the four gridlines land on whole
 * pounds: 8,520 tops out at 10k, and 11,160 at 12k with 3k steps.
 */
function ceilingOf(cents: number): number {
  const poundsValue = cents / 100;
  if (poundsValue <= 0) return 100;
  const magnitude = 10 ** Math.floor(Math.log10(poundsValue));
  for (const step of [1, 1.2, 1.5, 2, 2.5, 3, 4, 5, 6, 8, 10]) {
    if (poundsValue <= step * magnitude) return step * magnitude * 100;
  }
  return 10 * magnitude * 100;
}

/** "8.5k" on an axis with no room for the full figure, "850" when it fits. */
function axisLabel(cents: number): string {
  const pounds = cents / 100;
  if (pounds >= 1000) {
    const thousands = pounds / 1000;
    return `${Number.isInteger(thousands) ? thousands : thousands.toFixed(1)}k`;
  }
  return String(Math.round(pounds));
}

/**
 * Revenue over time.
 *
 * The months are what the API serves, oldest first. The yearly range is the same
 * rows added up by year, not a second read and not a second curve. The weekly
 * range has no series behind it, so it stays visible and disabled: a line drawn
 * from nothing would be a lie with a nice shape.
 */
export function RevenuePanel({ months }: { months: MonthPoint[] }) {
  const [range, setRange] = useState<Range>('months');
  const gradientId = useId().replace(/[:]/g, '');

  const series: Series[] =
    range === 'months'
      ? months.map((row) => ({
          label: formatMonthName(`${row.month}-01`),
          cents: row.grossCents,
          payments: row.paymentCount,
        }))
      : Object.values(
          months.reduce<Record<string, Series>>((byYear, row) => {
            const year = row.month.slice(0, 4);
            const existing = byYear[year];
            byYear[year] = {
              label: year,
              cents: (existing?.cents ?? 0) + row.grossCents,
              payments: (existing?.payments ?? 0) + row.paymentCount,
            };
            return byYear;
          }, {}),
        );

  const total = series.reduce((sum, point) => sum + point.cents, 0);
  const totalPayments = series.reduce((sum, point) => sum + point.payments, 0);
  const currency = months[months.length - 1]?.currency ?? 'EGP';
  const max = ceilingOf(Math.max(0, ...series.map((point) => point.cents)));
  const rangeName = range === 'months' ? t('إجمالي الأشهر المعروضة') : t('إجمالي السنوات المعروضة');

  const x = (index: number) =>
    series.length <= 1 ? W / 2 : INSET + (index / (series.length - 1)) * (W - INSET * 2);
  const y = (cents: number) => H - (cents / max) * H;

  const line = series.map((point, index) => `${index === 0 ? 'M' : 'L'}${x(index).toFixed(1)},${y(point.cents).toFixed(1)}`).join(' ');
  const area = `${line} L${x(series.length - 1).toFixed(1)},${H} L${x(0).toFixed(1)},${H} Z`;
  const levels = [0, 0.25, 0.5, 0.75, 1];

  return (
    <section className="surface-raised rounded-card px-4 pb-3 pt-3.5">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div className="flex items-center gap-2.5">
          <span className="grid size-[30px] shrink-0 place-items-center rounded-[10px] bg-gradient-to-b from-[#ff2a33] to-[#bf0f17] shadow-[0_10px_22px_-12px_rgba(230,23,31,1),inset_0_1px_0_rgba(255,255,255,0.35)]">
            <Icon name="chart-line" size={16} className="text-[#1a0507]" />
          </span>
          <span className="text-[13px] font-bold text-fg">{t('نمو الإيرادات')}</span>
        </div>

        <div className="flex items-center gap-2.5">
          <div className="flex items-center gap-0.5 rounded-[11px] border border-hairline bg-[#0d0d0d] p-[3px]">
            <RangeButton active={range === 'years'} onClick={() => setRange('years')} label={t('سنة')} />
            <RangeButton active={range === 'months'} onClick={() => setRange('months')} label={t('أشهر')} />
            <button
              type="button"
              disabled
              title={t('الأسبوعي غير متاح حتى توجد سلسلة أسبوعية')}
              className="cursor-not-allowed rounded-lg px-3.5 py-1.5 text-[10.5px] font-semibold text-[#5c5c5f]"
            >
              {t('أسبوعي')}
            </button>
          </div>

          <button
            type="button"
            disabled
            title={t('المدى غير متاح حتى توجد سلسلة أسبوعية')}
            className="flex cursor-not-allowed items-center gap-1.5 rounded-[11px] border border-hairline bg-[#0d0d0d] px-3 py-1.5 text-[10.5px] font-semibold text-[#5c5c5f]"
          >
            {t('سنوي')}
            <Icon name="chevron-down" size={11} />
          </button>
        </div>
      </div>

      {series.length < 2 ? (
        <div className="mt-3 flex min-h-[150px] flex-col justify-center rounded-[18px] border border-hairline bg-surface px-4 py-6 text-center">
          <p className="num flex items-baseline justify-center gap-1.5 text-[26px] text-fg" dir="ltr">
            {new Intl.NumberFormat('en-GB').format(total / 100)}
            <span className="text-[13px] font-semibold text-[#b6b6b9]">{t('ج.م')}</span>
          </p>
          <p className="mt-1 text-[12px] text-fg-dim">
            {rangeName} · {counted(totalPayments, 'payment')}
          </p>
          <p className="mt-3 text-[12px] text-fg-secondary">
            {series.length === 0
              ? t('لا مدفوعات مسجّلة بعد، فلا يوجد خط يُرسم.')
              : range === 'months'
                ? t('شهر واحد مسجّل حتى الآن، فلا يوجد خط يُرسم بعد.')
                : t('سنة واحدة مسجّلة حتى الآن، فلا يوجد خط يُرسم بعد.')}
          </p>
        </div>
      ) : (
        <div className="mt-3" dir="ltr">
          <div className="relative h-[150px]">
            <div className="absolute inset-y-0 left-0 w-11">
              {levels.map((level) => (
                <span
                  key={level}
                  className="num absolute right-2 -translate-y-1/2 text-[10px] font-semibold text-[#7d7d80]"
                  style={{ top: `${(1 - level) * 100}%` }}
                >
                  {axisLabel(max * level)}
                </span>
              ))}
            </div>

            <div className="absolute inset-y-0 left-12 right-0">
              <svg
                viewBox={`0 0 ${W} ${H}`}
                preserveAspectRatio="none"
                className="absolute inset-0 h-full w-full"
                role="img"
                aria-label={t('نمو الإيرادات')}
              >
                <defs>
                  <linearGradient id={`revenue-${gradientId}`} x1="0" y1="0" x2="0" y2="1">
                    <stop offset="0" stopColor="#ff3b41" stopOpacity="0.40" />
                    <stop offset="0.62" stopColor="#e6171f" stopOpacity="0.10" />
                    <stop offset="1" stopColor="#e6171f" stopOpacity="0" />
                  </linearGradient>
                </defs>

                {levels.map((level) => (
                  <line
                    key={level}
                    x1="0"
                    x2={W}
                    y1={H * level}
                    y2={H * level}
                    stroke="rgba(255,255,255,0.07)"
                    strokeWidth="1"
                    vectorEffect="non-scaling-stroke"
                  />
                ))}

                {series.map((point, index) => (
                  <line
                    key={`v-${point.label}`}
                    x1={x(index)}
                    x2={x(index)}
                    y1="0"
                    y2={H}
                    stroke="rgba(255,255,255,0.05)"
                    strokeWidth="1"
                    vectorEffect="non-scaling-stroke"
                  />
                ))}

                <path d={area} fill={`url(#revenue-${gradientId})`} />
                <path
                  d={line}
                  fill="none"
                  stroke="#ff4a50"
                  strokeWidth="2.6"
                  strokeLinecap="round"
                  strokeLinejoin="round"
                  vectorEffect="non-scaling-stroke"
                />
              </svg>

              {series.map((point, index) => (
                <span
                  key={`dot-${point.label}`}
                  className="absolute size-[9px] -translate-x-1/2 -translate-y-1/2 rounded-full border-[2.5px] border-[#ff4a50] bg-[#0b0b0b]"
                  style={{ left: `${(x(index) / W) * 100}%`, top: `${(1 - point.cents / max) * 100}%` }}
                  title={tt`${point.label}: ${formatCents(point.cents, currency)}`}
                />
              ))}
            </div>
          </div>

          <div className="ml-12 flex justify-between pe-1">
            {series.map((point) => (
              <span key={`ax-${point.label}`} className="text-[10px] font-semibold text-[#7d7d80]">
                {point.label}
              </span>
            ))}
          </div>
        </div>
      )}
    </section>
  );
}

function RangeButton({ active, onClick, label }: { active: boolean; onClick: () => void; label: string }) {
  return (
    <button
      type="button"
      onClick={onClick}
      aria-pressed={active}
      className={cn(
        'rounded-lg px-3.5 py-1.5 text-[10.5px] font-semibold transition-colors',
        active
          ? 'bg-gradient-to-b from-[#f01d26] to-[#c11119] text-white shadow-[0_8px_18px_-12px_rgba(230,23,31,1),inset_0_1px_0_rgba(255,255,255,0.2)]'
          : 'text-[#9d9da0] hover:text-fg',
      )}
    >
      {label}
    </button>
  );
}
