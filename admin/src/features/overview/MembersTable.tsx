import type { AdminClientRow } from '../../domain/client';
import type { Read } from '../../data/overview';
import type { SubscriptionStatus } from '../../lib/database.types';
import { SUBSCRIPTION_STATUS_LABELS, planLabel } from '../../domain/subscription';
import { t } from '../../lib/copy';
import { Icon } from '../../ui/Icon';

/** The pill a row's status wears: red while it runs, gold while it waits, grey when it does not. */
const PILL: Record<string, string> = {
  active: 'bg-gradient-to-b from-[#ff2a33] to-[#c11119] text-white shadow-[0_8px_16px_-10px_rgba(230,23,31,1),inset_0_1px_0_rgba(255,255,255,0.25)]',
  pending: 'bg-gradient-to-b from-[#ffcf5c] to-[#d99b00] text-[#241a00] shadow-[0_8px_16px_-10px_rgba(255,197,61,0.9),inset_0_1px_0_rgba(255,255,255,0.35)]',
  past_due: 'bg-gradient-to-b from-[#ffcf5c] to-[#d99b00] text-[#241a00] shadow-[0_8px_16px_-10px_rgba(255,197,61,0.9),inset_0_1px_0_rgba(255,255,255,0.35)]',
  none: 'bg-white/[0.08] text-[#a9a9ac] shadow-[inset_0_1px_0_rgba(255,255,255,0.08)]',
};

const MUTED = 'bg-white/[0.06] text-[#a9a9ac] shadow-[inset_0_1px_0_rgba(255,255,255,0.08)]';

function StatusPill({ status }: { status: SubscriptionStatus | null }) {
  const label = status ? SUBSCRIPTION_STATUS_LABELS[status] : t('بدون اشتراك');
  return (
    <span
      className={`inline-flex h-6 items-center justify-center whitespace-nowrap rounded-lg px-3 text-[10.5px] font-bold ${PILL[status ?? 'none'] ?? MUTED}`}
    >
      {label}
    </span>
  );
}

/**
 * The newest people on the platform.
 *
 * Five rows, in the order the API hands them over: newest account first. The
 * plan is the duration the club sold, in Arabic; the join date is the calendar
 * date the record carries.
 */
export function MembersTable({ read }: { read: Read<AdminClientRow> }) {
  return (
    <section className="surface-raised min-w-0 rounded-card px-4 pb-3 pt-3.5">
      <div className="flex items-center gap-2.5">
        <span className="grid size-[30px] shrink-0 place-items-center rounded-[10px] bg-gradient-to-b from-[#ff2a33] to-[#bf0f17] shadow-[0_10px_22px_-12px_rgba(230,23,31,1),inset_0_1px_0_rgba(255,255,255,0.35)]">
          <Icon name="user-plus" size={16} className="text-[#1a0507]" />
        </span>
        <span className="text-[13px] font-bold text-fg">{t('أحدث الأعضاء')}</span>
      </div>

      {read.state === 'unreadable' ? (
        <p className="mt-3 pb-3 text-[12px] leading-relaxed text-fg-secondary">{read.reason}</p>
      ) : read.rows.length === 0 ? (
        <p className="mt-3 pb-3 text-[12px] text-fg-secondary">{t('لا يوجد عملاء على المنصة بعد.')}</p>
      ) : (
        <div className="min-w-0 overflow-x-auto">
        <table className="mt-2 w-full border-collapse">
          <thead>
            <tr>
              <th className="border-b border-white/[0.08] px-2 py-1.5 text-start text-[10.5px] font-semibold text-[#9d9da0]">
                {t('الاسم')}
              </th>
              <th className="border-b border-white/[0.08] px-2 py-1.5 text-start text-[10.5px] font-semibold text-[#9d9da0]">
                {t('نوع الاشتراك')}
              </th>
              <th className="border-b border-white/[0.08] px-2 py-1.5 text-start text-[10.5px] font-semibold text-[#9d9da0]">
                {t('تاريخ الانضمام')}
              </th>
              <th className="border-b border-white/[0.08] px-2 py-1.5 text-end text-[10.5px] font-semibold text-[#9d9da0]">
                {t('الحالة')}
              </th>
            </tr>
          </thead>
          <tbody>
            {read.rows.map((row) => (
              <tr key={row.id} className="last:[&>td]:border-0">
                <td className="border-b border-white/[0.035] px-2 py-1.5 text-[11.5px] text-fg">{row.name}</td>
                <td className="border-b border-white/[0.035] px-2 py-1.5 text-[11.5px] text-[#c2c2c5]">
                  {planLabel(row.planName)}
                </td>
                <td className="border-b border-white/[0.035] px-2 py-1.5">
                  <span className="num text-[11px] font-semibold text-[#d6d6d8]" dir="ltr">
                    {row.joinedAt.slice(0, 10)}
                  </span>
                </td>
                <td className="border-b border-white/[0.035] px-2 py-1.5 text-end">
                  <StatusPill status={row.subscriptionStatus} />
                </td>
              </tr>
            ))}
          </tbody>
        </table>
        </div>
      )}
    </section>
  );
}
