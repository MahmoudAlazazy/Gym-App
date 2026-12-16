import type { SignupWeek } from '../../data/overview';
import { formatDay } from '../../lib/format';
import { counted } from '../../lib/arabic';
import { t, tt } from '../../lib/copy';

/**
 * Sign-ups per week. The bars grow from the floor in sequence when the chart
 * mounts (CSS `grow-bar`, one delay per bar) and lift to full red on hover.
 * No library, no layout thrash: the height is set once, the animation is a
 * transform. The total lives in the card header, not on the axis, so the axis
 * only ever carries dates.
 */
export function SignupChart({ weeks, truncated }: { weeks: SignupWeek[]; truncated: boolean }) {
  const max = Math.max(1, ...weeks.map((week) => week.count));

  // One week is not a trend: a single bar stretches to the full width and reads
  // as a solid block, and both ends of the axis carry the same date. Say the
  // number instead of drawing a shape that means nothing.
  if (weeks.length <= 1) {
    const only = weeks[0];
    return (
      <div className="mt-4 rounded-xl border border-hairline bg-surface px-4 py-5 text-sm leading-relaxed text-fg-secondary">
        {only
          ? tt`${counted(only.count, 'account')} في أسبوع ${formatDay(only.weekStart)}. مفيش أسابيع أقدم في السجل، فالرسم يبدأ من هنا.`
          : t('لا توجد تسجيلات بعد.')}
      </div>
    );
  }

  return (
    <div className="mt-4">
      <div className="flex h-36 items-end gap-1.5">
        {weeks.map((week, index) => (
          <div key={week.weekStart} className="group relative flex h-full flex-1 flex-col items-center justify-end">
            <span className="pointer-events-none absolute -top-1 text-[10px] font-semibold text-fg-secondary opacity-0 transition-opacity duration-150 group-hover:opacity-100">
              {week.count}
            </span>
            <div
              className="w-full origin-bottom rounded-t-[3px] bg-red/60 transition-colors duration-200 group-hover:bg-red"
              style={{
                height: `${Math.max(week.count === 0 ? 2 : (week.count / max) * 100, 2)}%`,
                animation: `grow-bar 620ms var(--ease-out-sharp) both`,
                animationDelay: `${index * 40}ms`,
              }}
              title={tt`${counted(week.count, 'account')} في أسبوع ${formatDay(week.weekStart)}`}
            />
          </div>
        ))}
      </div>
      <div className="mt-2 flex items-center justify-between text-[11px] text-fg-dim">
        <span>{t('أسبوع')}{' '}{formatDay(weeks[0]?.weekStart ?? null)}</span>
        <span>{t('أسبوع')}{' '}{formatDay(weeks[weeks.length - 1]?.weekStart ?? null)}</span>
      </div>
      {truncated ? (
        <p className="mt-2 text-[11px] text-gold">{t('قرأنا آخر 1,000 ملف شخصي فقط، فالأسابيع الأقدم قد تكون أقل من الحقيقة.')}</p>
      ) : null}
    </div>
  );
}
