import type { SignupWeek } from '../../data/overview';
import { formatDay } from '../../lib/format';

export function SignupChart({ weeks, truncated }: { weeks: SignupWeek[]; truncated: boolean }) {
  const max = Math.max(1, ...weeks.map((week) => week.count));
  const total = weeks.reduce((sum, week) => sum + week.count, 0);

  return (
    <div className="mt-3 rounded-[20px] border border-hairline bg-surface px-5 py-4">
      <div className="flex h-32 items-end gap-1.5">
        {weeks.map((week) => (
          <div key={week.weekStart} className="group relative flex h-full flex-1 flex-col items-center justify-end">
            <div
              className="w-full rounded-t-[3px] bg-red/70 transition-colors group-hover:bg-red"
              style={{ height: `${Math.max(week.count === 0 ? 2 : (week.count / max) * 100, 2)}%` }}
              title={`${week.count} new ${week.count === 1 ? 'account' : 'accounts'} in the week of ${formatDay(week.weekStart)}`}
            />
          </div>
        ))}
      </div>
      <div className="mt-2 flex items-center justify-between text-[11px] text-fg-dim">
        <span>{formatDay(weeks[0]?.weekStart ?? null)}</span>
        <span>{total} new in the window</span>
        <span>{formatDay(weeks[weeks.length - 1]?.weekStart ?? null)}</span>
      </div>
      {truncated ? (
        <p className="mt-2 text-[11px] text-gold">Only the newest 1,000 profiles were read, so the earliest weeks may undercount.</p>
      ) : null}
    </div>
  );
}
