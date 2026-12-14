import { useState } from 'react';
import { Link } from 'react-router-dom';
import { keepPreviousData, useQuery } from '@tanstack/react-query';
import { CLIENTS_PAGE_SIZE, listClients } from '../../data/clients';
import { GOAL_LABELS, STATUS_LABELS } from '../../domain/client';
import { formatDay } from '../../lib/format';
import { counted } from '../../lib/arabic';
import { useDebounced } from '../../lib/useDebounced';
import { Badge } from '../../ui/Badge';
import { Button } from '../../ui/Button';
import { EmptyState } from '../../ui/EmptyState';
import { Notice } from '../../ui/Notice';
import { Pagination } from '../../ui/Pagination';
import { ScreenHeader } from '../../ui/ScreenHeader';
import { SearchInput } from '../../ui/SearchInput';
import { RowsSkeleton } from '../../ui/Skeleton';
import { t, tt } from '../../lib/copy';
import { Avatar } from '../../ui/Avatar';

const STATUS_TONE = {
  active: 'green',
  pending: 'gold',
  past_due: 'red',
  canceled: 'neutral',
  expired: 'neutral',
  rejected: 'red',
} as const;

export default function ClientsPage() {
  const [search, setSearch] = useState('');
  const [page, setPage] = useState(0);
  const debounced = useDebounced(search);

  const clients = useQuery({
    queryKey: ['clients', debounced, page],
    queryFn: () => listClients({ search: debounced, page }),
    placeholderData: keepPreviousData,
  });

  return (
    <div className="space-y-6">
      <ScreenHeader
        eyebrow={t('العملاء')}
        title={t('كل العملاء')}
        subtitle={
          clients.data
            ? tt`${counted(clients.data.total, 'account')}، الأحدث أولًا.`
            : t('جارٍ تحميل الحسابات.')
        }
      />

      <div className="max-w-sm">
        <SearchInput
          label={t('ابحث باسم العميل')}
          value={search}
          onChange={(value) => {
            setSearch(value);
            setPage(0);
          }}
          placeholder={t('ابحث بالاسم')}
        />
      </div>

      {clients.data?.subscriptionsLookBlocked ? (
        <Notice tone="warn" title={t('الاشتراكات تبدو محجوبة لا فارغة')}>
          {' '}{t('كل عميل في هذه الصفحة بلا اشتراك. هذا شكل سياسة قراءة ناقصة للأدمن: الصفوف موجودة، وهذا الحساب لا يراها. شغّل')}{' '}
          <code className="rounded bg-white/5 px-1.5 py-0.5">supabase/19-admin-console.sql</code>.
        </Notice>
      ) : null}

      {clients.isError ? (
        <EmptyState
          title={t('تعذّرت قراءة العملاء')}
          body={clients.error.message}
          action={<Button variant="secondary" onClick={() => void clients.refetch()}>{t('أعد المحاولة')}</Button>}
        />
      ) : clients.isPending ? (
        <RowsSkeleton />
      ) : clients.data.rows.length === 0 ? (
        <EmptyState
          title={debounced ? t('لا يوجد عميل بهذا الاسم') : t('لا يوجد عملاء بعد')}
          body={
            debounced
              ? tt`لا يوجد حساب بهذا الاسم "${debounced}".`
              : t('كل حساب يبدأ عميلًا: التطبيق ينشئ صف الملف الشخصي عند التسجيل. إذا وُجدت حسابات وهذه القائمة فارغة، فسياسة قراءة الأدمن ناقصة.')
          }
        />
      ) : (
        <>
          <div className="table-frame reveal">
            <table className="data-table">
              <thead>
                <tr>
                  <th className="px-4 py-3 font-semibold text-fg-secondary">{t('العميل')}</th>
                  <th className="px-4 py-3 font-semibold text-fg-secondary">{t('المدرب')}</th>
                  <th className="px-4 py-3 font-semibold text-fg-secondary">{t('الاشتراك')}</th>
                  <th className="px-4 py-3 font-semibold text-fg-secondary">{t('الهدف')}</th>
                  <th className="num px-4 py-3 text-end font-semibold text-fg-secondary">{t('انضم')}</th>
                </tr>
              </thead>
              <tbody>
                {clients.data.rows.map((client) => (
                  <tr key={client.id} className="border-b border-hairline transition-colors last:border-b-0 hover:bg-white/[0.03]">
                    <td className="px-4 py-3">
                      <div className="flex items-center gap-3">
                        <Avatar name={client.name} src={client.avatarUrl} size={34} />
                        <Link to={`/clients/${client.id}`} className="font-medium text-fg hover:text-red">
                          {client.name}
                        </Link>
                      </div>
                    </td>
                    <td className="px-4 py-3 text-fg-secondary">{client.coachName ?? <span className="text-fg-dim">{t('بدون مدرب')}</span>}</td>
                    <td className="px-4 py-3">
                      {client.subscriptionStatus ? (
                        <span className="flex items-center gap-2">
                          <Badge tone={STATUS_TONE[client.subscriptionStatus]}>{STATUS_LABELS[client.subscriptionStatus]}</Badge>
                          {client.planName ? <span className="text-[11px] text-fg-dim">{client.planName}</span> : null}
                        </span>
                      ) : (
                        <span className="text-[11px] text-fg-dim">{t('بدون اشتراك')}</span>
                      )}
                    </td>
                    <td className="px-4 py-3 text-fg-secondary">
                      {client.goal ? (
                        <span className={client.goalComplete ? undefined : 'text-fg-dim'}>
                          {GOAL_LABELS[client.goal]}
                        </span>
                      ) : (
                        <span className="text-fg-dim">—</span>
                      )}
                    </td>
                    <td className="num px-4 py-3 text-end text-[11px] text-fg-dim">{formatDay(client.joinedAt)}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
          <Pagination
            page={page}
            pageSize={CLIENTS_PAGE_SIZE}
            total={clients.data.total}
            onPage={setPage}
            kind="client"
          />
        </>
      )}
    </div>
  );
}
