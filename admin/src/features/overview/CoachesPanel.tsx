import type { Read } from '../../data/overview';
import type { CoachStanding } from '../../data/overview';
import { formatCents } from '../../domain/money';
import { t, tt } from '../../lib/copy';
import { Avatar } from '../../ui/Avatar';
import { Icon } from '../../ui/Icon';

/**
 * The coaches who brought in the most money, each measured against the one
 * above the rest: the bar is the share of the top earner's gross, so a coach
 * with half the money has half the bar.
 */
export function CoachesPanel({ read }: { read: Read<CoachStanding> }) {
  return (
    <section className="surface-raised rounded-card px-4 pb-3 pt-3.5">
      <div className="flex items-center gap-2.5">
        <span className="grid size-[30px] shrink-0 place-items-center rounded-[10px] bg-gradient-to-b from-[#ff2a33] to-[#bf0f17] shadow-[0_10px_22px_-12px_rgba(230,23,31,1),inset_0_1px_0_rgba(255,255,255,0.35)]">
          <Icon name="trophy" size={16} className="text-[#1a0507]" />
        </span>
        <span className="text-[13px] font-bold text-fg">{t('أداء المدربين')}</span>
      </div>

      {read.state === 'unreadable' ? (
        <p className="mt-3 text-[12px] leading-relaxed text-fg-secondary">{read.reason}</p>
      ) : read.rows.length === 0 ? (
        <p className="mt-3 text-[12px] text-fg-secondary">{t('لا يوجد مدرب عليه إيراد مسجّل بعد.')}</p>
      ) : (
        <ul className="mt-1">
          {read.rows.map((row) => (
            <li
              key={row.coachId}
              className="flex items-center gap-3 border-b border-white/[0.045] py-2.5 last:border-0"
            >
              <Avatar name={row.name} src={row.avatarUrl} size={32} />
              <span className="w-[104px] shrink-0 truncate text-[12px] font-semibold text-fg">{row.name}</span>
              <span
                className="h-[7px] flex-1 overflow-hidden rounded-full bg-white/10"
                dir="ltr"
                title={tt`${row.name}: ${formatCents(row.grossCents, row.currency)}`}
              >
                <span
                  className="block h-full rounded-full bg-gradient-to-r from-[#ff3b41] to-[#c11119] shadow-[0_0_14px_rgba(230,23,31,0.55)]"
                  style={{ width: `${row.sharePercent}%` }}
                />
              </span>
              <span className="num w-11 shrink-0 text-end text-[14px] font-bold text-fg" dir="ltr">
                {row.sharePercent}%
              </span>
            </li>
          ))}
        </ul>
      )}
    </section>
  );
}
