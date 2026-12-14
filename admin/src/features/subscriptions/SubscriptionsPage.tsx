import { useState } from 'react';
import { keepPreviousData, useQuery } from '@tanstack/react-query';
import { Link } from 'react-router-dom';
import { listSubscriptions, SUBSCRIPTIONS_PAGE_SIZE } from '../../data/subscriptions';
import { formatCents } from '../../domain/money';
import { periodLabel, SUBSCRIPTION_STATUS_LABELS, SUBSCRIPTION_STATUS_TONE } from '../../domain/subscription';
import { formatDay } from '../../lib/format';
import { counted } from '../../lib/arabic';
import type { SubscriptionStatus } from '../../lib/database.types';
import { Badge } from '../../ui/Badge';
import { Button } from '../../ui/Button';
import { Card, CardHeader } from '../../ui/Card';
import { EmptyState } from '../../ui/EmptyState';
import { Pagination } from '../../ui/Pagination';
import { ScreenHeader } from '../../ui/ScreenHeader';
import { SearchInput } from '../../ui/SearchInput';
import { Skeleton } from '../../ui/Skeleton';
import { useDebounced } from '../../lib/useDebounced';
import { t, tt } from '../../lib/copy';

const FILTERS: { value: SubscriptionStatus | ''; label: string }[] = [
  { value: 'active', get label() { return t('نشط'); } },
  { value: 'pending', get label() { return t('تحت المراجعة'); } },
  { value: 'past_due', get label() { return t('متأخر'); } },
  { value: 'canceled', get label() { return t('ملغي'); } },
  { value: 'expired', get label() { return t('منتهي'); } },
  { value: 'rejected', get label() { return t('مرفوض'); } },
  { value: '', get label() { return t('الكل'); } },
];

/**
 * Every subscription on the platform, or a coach's own.
 *
 * The same screen for both: the query carries no role filter, and
 * subscriptions_select_party decides what comes back. A coach who opens it sees
 * his subscriptions; an admin sees all of them.
 */
export default function SubscriptionsPage() {
  const [status, setStatus] = useState<SubscriptionStatus | ''>('active');
  const [search, setSearch] = useState('');
  const [page, setPage] = useState(0);
  const debounced = useDebounced(search, 250);

  const subscriptions = useQuery({
    queryKey: ['subscriptions', status, debounced, page],
    queryFn: () => listSubscriptions({ status: status === '' ? null : status, search: debounced, page }),
    placeholderData: keepPreviousData,
  });

  const rows = subscriptions.data?.rows ?? [];
  const total = subscriptions.data?.total ?? 0;

  return (
    <div className="space-y-6">
      <ScreenHeader
        eyebrow={t('الاشتراكات')}
        title={t('الاشتراكات')}
        subtitle={t('كل اشتراك على المنصة، بحالته وخطته وفترته. يرى المدرب اشتراكاته وحدها بحكم صلاحيات قاعدة البيانات.')}
      />

      <Card>
        <CardHeader label={t('القائمة')} action={<span className="num text-[11px] text-fg-dim">{counted(total, 'subscription')}</span>} />

        <div className="flex flex-wrap items-center gap-2 px-5 pt-3">
          <div className="flex flex-nowrap gap-1 overflow-x-auto">
            {FILTERS.map((filter) => (
              <button
                key={filter.label}
                type="button"
                onClick={() => {
                  setStatus(filter.value);
                  setPage(0);
                }}
                aria-pressed={status === filter.value}
                className="chip"
              >
                {filter.label}
              </button>
            ))}
          </div>
          <div className="ms-auto w-full sm:w-64">
            <SearchInput value={search} onChange={setSearch} label={t('ابحث في الاشتراكات')} placeholder={t('ابحث باسم العميل أو المدرب')} />
          </div>
        </div>

        <div className="px-5 pb-5 pt-3">
          {subscriptions.isPending ? (
            <div className="space-y-1.5">
              {Array.from({ length: 5 }, (_, index) => (
                <Skeleton key={index} className="h-12 w-full rounded-inner" />
              ))}
            </div>
          ) : subscriptions.error ? (
            <EmptyState
              icon="alert"
              title={t('تعذّرت قراءة الاشتراكات')}
              body={String(subscriptions.error)}
              action={
                <Button variant="secondary" onClick={() => void subscriptions.refetch()}>
                  {' '}{t('أعد المحاولة')}{' '}</Button>
              }
            />
          ) : rows.length === 0 ? (
            <EmptyState
              icon="calendar"
              title={t('لا يوجد اشتراكات في الفلتر ده')}
              body={
                status === 'active'
                  ? t('لا يوجد اشتراك نشط الآن. جرّب فلتر تاني، أو اطّلع على الإيصالات التي مستنية المراجعة.')
                  : t('لا يوجد اشتراك بالحالة دي. جرّب «الكل» تشوف كل شيء.')
              }
            />
          ) : (
            <div className="table-frame">
              <table className="data-table">
                <thead>
                  <tr>
                    <th>{t('العميل')}</th>
                    <th>{t('المدرب')}</th>
                    <th>{t('الخطة')}</th>
                    <th>{t('القيمة')}</th>
                    <th>{t('الحالة')}</th>
                    <th>{t('الفترة')}</th>
                  </tr>
                </thead>
                <tbody>
                  {rows.map((row) => (
                    <tr key={row.id}>
                      <td>
                        <Link to={`/clients/${row.clientId}`} className="font-medium text-fg hover:text-red">
                          {row.clientName ?? t('من غير اسم')}
                        </Link>
                      </td>
                      <td>
                        <Link to={`/coaches/${row.coachId}`} className="text-fg-secondary hover:text-fg">
                          {row.coachName ?? t('مدرب من غير اسم')}
                        </Link>
                      </td>
                      <td className="text-fg-secondary">{row.planName ?? t('الخطة غير موجودة')}</td>
                      <td className="num whitespace-nowrap text-fg-secondary">
                        {row.priceCents === null ? '—' : formatCents(row.priceCents, row.currency)}
                      </td>
                      <td>
                        <Badge tone={SUBSCRIPTION_STATUS_TONE[row.status]}>{SUBSCRIPTION_STATUS_LABELS[row.status]}</Badge>
                      </td>
                      <td className="whitespace-nowrap text-fg-dim">
                        {row.status === 'active'
                          ? periodLabel(row.periodEnd)
                          : row.startedAt
                            ? tt`بدأ ${formatDay(row.startedAt)}`
                            : t('لم يبدأ')}
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          )}

          {total > SUBSCRIPTIONS_PAGE_SIZE ? (
            <div className="pt-3">
              <Pagination page={page} pageSize={SUBSCRIPTIONS_PAGE_SIZE} total={total} onPage={setPage} kind="subscription" />
            </div>
          ) : null}
        </div>
      </Card>
    </div>
  );
}
