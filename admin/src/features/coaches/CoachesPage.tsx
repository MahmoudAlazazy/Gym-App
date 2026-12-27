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
import { Pagination } from '../../ui/Pagination';
import { ScreenHeader } from '../../ui/ScreenHeader';
import { SearchInput } from '../../ui/SearchInput';
import { RowsSkeleton } from '../../ui/Skeleton';
import { t, tt } from '../../lib/copy';
import { Avatar } from '../../ui/Avatar';

const LISTING_TONE = { listed: 'green', hidden: 'gold', pending: 'neutral' } as const;
const LISTING_LABEL = { get listed() { return t('ظاهر'); }, get hidden() { return t('مخفي'); }, get pending() { return t('لم يقدّم'); } } as const;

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
        eyebrow={t('المدربين')}
        title={t('كل المدربين')}
        subtitle={
          coaches.data
            ? tt`${counted(coaches.data.total, 'coach')} في الدليل.`
            : t('جارٍ تحميل الدليل.')
        }
      />

      <div className="max-w-sm">
        <SearchInput
          label={t('ابحث باسم المدرب')}
          value={search}
          onChange={(value) => {
            setSearch(value);
            setPage(0);
          }}
          placeholder={t('ابحث بالاسم')}
        />
      </div>

      {coaches.isError ? (
        <EmptyState
          title={t('تعذّرت قراءة المدربين')}
          body={coaches.error.message}
          action={<Button variant="secondary" onClick={() => void coaches.refetch()}>{t('أعد المحاولة')}</Button>}
        />
      ) : coaches.isPending ? (
        <RowsSkeleton />
      ) : coaches.data.rows.length === 0 ? (
        <EmptyState
          title={debounced ? t('لا يوجد مدرب بهذا الاسم') : t('لا يوجد مدربون بعد')}
          body={
            debounced
              ? tt`لا يوجد مدرب في الدليل بالاسم "${debounced}".`
              : t('المدرب يظهر هنا بعد قبول طلبه. الدليل يُكتب بالقبول، لا يدويًا.')
          }
        />
      ) : (
        <>
          <div className="table-frame reveal">
            <table className="data-table">
              <thead>
                <tr>
                  <th className="px-4 py-3 font-semibold text-fg-secondary">{t('المدرب')}</th>
                  <th className="px-4 py-3 font-semibold text-fg-secondary">{t('الظهور')}</th>
                  <th className="num px-4 py-3 text-end font-semibold text-fg-secondary">{t('العملاء')}</th>
                  <th className="num px-4 py-3 text-end font-semibold text-fg-secondary">
                    {t('إجمالي المدفوع')}
                    {coaches.data?.earningsUnavailable ? (
                      // The column has no source, so it is empty rather than
                      // zero. Said on the header, where the eye already is,
                      // instead of a notice that pushes the table down.
                      <span className="ms-1 font-normal text-[11px] text-gold">· {t('غير مقروء')}</span>
                    ) : null}
                  </th>
                  <th className="num px-4 py-3 text-end font-semibold text-fg-secondary">
                    {commissionApplies ? t('بعد العمولة') : t('العمولة')}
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
                        <div className="flex items-center gap-3">
                          <Avatar name={coach.name} src={coach.avatarUrl} size={34} />
                          <div>
                            <p className="font-medium text-fg">{coach.name}</p>
                            <p className="text-[11px] text-fg-dim">
                              {[coach.headline, coach.city].filter(Boolean).join(' · ') || t('لا يوجد وصف بعد')}
                            </p>
                          </div>
                        </div>
                      </td>
                      <td className="px-4 py-3">
                        <Badge tone={LISTING_TONE[state]}>{LISTING_LABEL[state]}</Badge>
                        <p className="mt-1 text-[11px] text-fg-dim">
                          {coach.reviewsCount > 0
                            ? `${coach.reviewsCount} ${coach.reviewsCount === 1 ? 'review' : 'reviews'} · ${coach.rating.toFixed(1)}`
                            : t('مفيش تقييمات بعد')}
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
                            {split?.reason === 'no-rate'
                              ? t('النسبة مش متحددة')
                              : split?.reason === 'no-basis'
                                ? t('أساس العمولة مش متحدد')
                                : t('مفيش عمولة على النوع ده')}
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
