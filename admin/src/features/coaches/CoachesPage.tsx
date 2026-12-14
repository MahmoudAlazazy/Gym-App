import { useState } from 'react';
import { keepPreviousData, useQuery } from '@tanstack/react-query';
import { COACHES_PAGE_SIZE, listCoaches } from '../../data/coaches';
import { readSettings } from '../../data/settings';
import { listingState } from '../../domain/coach';
import { commission, commissionCovers } from '../../domain/commission';
import { formatCents } from '../../domain/money';
import { toCommissionConfig } from '../../domain/settings';
import { useDebounced } from '../../lib/useDebounced';
import { counted } from '../../lib/arabic';
import { Badge } from '../../ui/Badge';
import { Button } from '../../ui/Button';
import { EmptyState } from '../../ui/EmptyState';
import { Notice } from '../../ui/Notice';
import { Pagination } from '../../ui/Pagination';
import { ScreenHeader } from '../../ui/ScreenHeader';
import { SearchInput } from '../../ui/SearchInput';
import { RowsSkeleton } from '../../ui/Skeleton';

const LISTING_TONE = { listed: 'green', hidden: 'gold', pending: 'neutral' } as const;
const LISTING_LABEL = { listed: 'ظاهر', hidden: 'مخفي', pending: 'لم يقدّم' } as const;

export default function CoachesPage() {
  const [search, setSearch] = useState('');
  const [page, setPage] = useState(0);
  const debounced = useDebounced(search);

  const coaches = useQuery({
    queryKey: ['coaches', debounced, page],
    queryFn: () => listCoaches({ search: debounced, page }),
    placeholderData: keepPreviousData,
  });
  const settings = useQuery({ queryKey: ['settings'], queryFn: readSettings });
  const config = toCommissionConfig(settings.data?.status === 'ok' ? settings.data.settings : null);
  const commissionApplies = commissionCovers(config, 'coach_subscription');

  return (
    <div className="space-y-6">
      <ScreenHeader
        eyebrow="المدربين"
        title="كل المدربين"
        subtitle={
          coaches.data
            ? `${counted(coaches.data.total, 'coach')} في الدليل.`
            : 'جارٍ تحميل الدليل.'
        }
      />

      <div className="max-w-sm">
        <SearchInput
          label="ابحث باسم المدرب"
          value={search}
          onChange={(value) => {
            setSearch(value);
            setPage(0);
          }}
          placeholder="ابحث بالاسم"
        />
      </div>

      {coaches.data?.earningsUnavailable ? (
        <Notice tone="warn" title="الإيرادات غير مقروءة">
          The coach_earnings view is missing, so the earnings column is blank rather than zero. Run{' '}
          <code className="rounded bg-white/5 px-1.5 py-0.5">supabase/19-admin-console.sql</code>.
        </Notice>
      ) : null}

      {coaches.isError ? (
        <EmptyState
          title="تعذّرت قراءة المدربين"
          body={coaches.error.message}
          action={<Button variant="secondary" onClick={() => void coaches.refetch()}>أعد المحاولة</Button>}
        />
      ) : coaches.isPending ? (
        <RowsSkeleton />
      ) : coaches.data.rows.length === 0 ? (
        <EmptyState
          title={debounced ? 'لا يوجد مدرب بهذا الاسم' : 'لا يوجد مدربون بعد'}
          body={
            debounced
              ? `لا يوجد مدرب في الدليل بالاسم "${debounced}".`
              : 'المدرب يظهر هنا بعد قبول طلبه. الدليل يُكتب بالقبول، لا يدويًا.'
          }
        />
      ) : (
        <>
          <div className="table-frame reveal">
            <table className="data-table">
              <thead>
                <tr>
                  <th className="px-4 py-3 font-semibold text-fg-secondary">المدرب</th>
                  <th className="px-4 py-3 font-semibold text-fg-secondary">الظهور</th>
                  <th className="num px-4 py-3 text-end font-semibold text-fg-secondary">العملاء</th>
                  <th className="num px-4 py-3 text-end font-semibold text-fg-secondary">إجمالي المدفوع</th>
                  <th className="num px-4 py-3 text-end font-semibold text-fg-secondary">
                    {commissionApplies ? 'بعد العمولة' : 'العمولة'}
                  </th>
                </tr>
              </thead>
              <tbody>
                {coaches.data.rows.map((coach) => {
                  const state = listingState(coach);
                  const split =
                    coach.grossCents !== null ? commission(config, 'coach_subscription', coach.grossCents) : null;
                  return (
                    <tr key={coach.id} className="border-b border-hairline transition-colors last:border-b-0 hover:bg-white/[0.03]">
                      <td className="px-4 py-3">
                        <p className="font-medium text-fg">{coach.name}</p>
                        <p className="text-[11px] text-fg-dim">
                          {[coach.headline, coach.city].filter(Boolean).join(' · ') || 'لا يوجد وصف بعد'}
                        </p>
                      </td>
                      <td className="px-4 py-3">
                        <Badge tone={LISTING_TONE[state]}>{LISTING_LABEL[state]}</Badge>
                        <p className="mt-1 text-[11px] text-fg-dim">
                          {coach.reviewsCount} {coach.reviewsCount === 1 ? 'review' : 'reviews'} · {coach.rating.toFixed(1)}
                        </p>
                      </td>
                      <td className="num px-4 py-3 text-end text-fg">{coach.clientsCount}</td>
                      <td className="num px-4 py-3 text-end text-fg">
                        {coach.grossCents === null ? (
                          <span className="text-fg-dim">{coaches.data.earningsUnavailable ? 'unreadable' : 'nothing yet'}</span>
                        ) : (
                          formatCents(coach.grossCents, coach.currency)
                        )}
                        {coach.paymentCount !== null && coach.paymentCount > 0 ? (
                          <p className="text-[11px] text-fg-dim">
                            {coach.paymentCount} {coach.paymentCount === 1 ? 'payment' : 'payments'}
                          </p>
                        ) : null}
                      </td>
                      <td className="num px-4 py-3 text-end">
                        {coach.grossCents === null ? (
                          <span className="text-fg-dim">—</span>
                        ) : split?.ok ? (
                          <span className="text-fg">{formatCents(split.netCents, coach.currency)}</span>
                        ) : (
                          <span className="text-[11px] text-fg-dim">
                            {split?.reason === 'no-rate' ? 'rate not set' : split?.reason === 'no-basis' ? 'basis not set' : 'basis does not cover it'}
                          </span>
                        )}
                      </td>
                    </tr>
                  );
                })}
              </tbody>
            </table>
          </div>
          <Pagination
            page={page}
            pageSize={COACHES_PAGE_SIZE}
            total={coaches.data.total}
            onPage={setPage}
            kind="coach"
          />
        </>
      )}
    </div>
  );
}
