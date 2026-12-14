import { Fragment, useState } from 'react';
import { keepPreviousData, useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useIdentity } from '../../app/identity';
import { PEOPLE_PAGE_SIZE, listAccounts, setAccountRole, setAccountStatus } from '../../data/people';
import { ROLE_LABELS, ROLE_TONE, STATUS_LABELS, STATUS_TONE } from '../../domain/account';
import { formatDay } from '../../lib/format';
import type { AccountStatus, Role } from '../../lib/database.types';
import { Avatar } from '../../ui/Avatar';
import { Badge } from '../../ui/Badge';
import { Button } from '../../ui/Button';
import { EmptyState } from '../../ui/EmptyState';
import { Notice } from '../../ui/Notice';
import { Pagination } from '../../ui/Pagination';
import { ScreenHeader } from '../../ui/ScreenHeader';
import { SearchInput } from '../../ui/SearchInput';
import { RowsSkeleton } from '../../ui/Skeleton';
import { t, tt } from '../../lib/copy';

const ROLE_FILTERS: { value: Role | ''; label: string }[] = [
  { value: '', get label() { return t('الكل'); } },
  { value: 'client', get label() { return t('العملاء'); } },
  { value: 'coach', get label() { return t('المدربين'); } },
  { value: 'admin', get label() { return t('أدمن'); } },
];

const STATUS_FILTERS: { value: AccountStatus | ''; label: string }[] = [
  { value: '', get label() { return t('أي حالة'); } },
  { value: 'active', get label() { return t('نشط'); } },
  { value: 'suspended', get label() { return t('موقوف'); } },
];

const ROLES: Role[] = ['client', 'coach', 'admin'];

type Pending =
  | { kind: 'role'; id: string; name: string; role: Role }
  | { kind: 'status'; id: string; name: string; suspend: boolean };

export default function PeoplePage() {
  const identity = useIdentity();
  const [search, setSearch] = useState('');
  const [role, setRole] = useState<Role | ''>('');
  const [status, setStatus] = useState<AccountStatus | ''>('');
  const [page, setPage] = useState(0);
  const [pending, setPending] = useState<Pending | null>(null);
  const queryClient = useQueryClient();

  const accounts = useQuery({
    queryKey: ['people', search, role, status, page],
    queryFn: () => listAccounts({ search, role: role === '' ? null : role, status: status === '' ? null : status, page }),
    placeholderData: keepPreviousData,
  });

  const change = useMutation({
    mutationFn: (input: Pending) =>
      input.kind === 'role' ? setAccountRole(input.id, input.role) : setAccountStatus(input.id, input.suspend),
    onSuccess: async () => {
      setPending(null);
      await queryClient.invalidateQueries({ queryKey: ['people'] });
      await queryClient.invalidateQueries({ queryKey: ['overview'] });
      await queryClient.invalidateQueries({ queryKey: ['coaches'] });
    },
  });

  const rows = accounts.data?.rows ?? [];

  return (
    <div className="space-y-6">
      <ScreenHeader
        eyebrow={t('الحسابات')}
        title={t('كل الحسابات')}
        subtitle={t('صف لكل حساب على المنصة: من هو، وما صلاحيته، وهل يستطيع الدخول.')}
      />

      <p className="max-w-3xl text-[12px] leading-relaxed text-fg-dim">
        {' '}{t('تغيير الصلاحية والإيقاف يعملان كدوال في قاعدة البيانات، والحدود في قاعدة البيانات نفسها: لا يمكنك تغيير صلاحيتك أو إيقاف نفسك، وآخر أدمن نشط لا يُخفَّض ولا يُوقَف. الإيقاف يمنع الدخول التالي أيضًا، فهو ليس ملصقًا على صف.')}{' '}</p>

      <div className="flex flex-wrap items-center gap-2">
        <div className="min-w-56 flex-1">
          <SearchInput
            label={t('ابحث بالاسم أو البريد')}
            value={search}
            onChange={(value) => {
              setSearch(value);
              setPage(0);
            }}
            placeholder={t('ابحث بالاسم أو البريد')}
          />
        </div>
        <div className="flex flex-wrap items-center gap-1.5">
          {ROLE_FILTERS.map((filter) => (
            <button
              key={filter.label}
              type="button"
              onClick={() => {
                setRole(filter.value);
                setPage(0);
              }}
              aria-pressed={role === filter.value}
              className="chip"
            >
              {filter.label}
            </button>
          ))}
        </div>
        <div className="flex flex-wrap items-center gap-1.5">
          {STATUS_FILTERS.map((filter) => (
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
      </div>

      {change.isError ? (
        <Notice tone="error" title={t('لم يتم التغيير')}>
          {change.error.message}
        </Notice>
      ) : null}

      {accounts.isError ? (
        /admin_accounts|PGRST202|does not exist|schema cache/i.test(accounts.error.message) ? (
          <Notice tone="warn" title={t('دوال الحسابات ليس على المشروع بعد')}>
            {' '}{t('هذه الشاشة تنادي')}{' '}<code className="rounded bg-white/5 px-1.5 py-0.5">admin_accounts()</code>{t('، وهو في')}{' '}
            <code className="rounded bg-white/5 px-1.5 py-0.5">supabase/23-admin-people.sql</code>{t('. شغّل هذا الملف ثم أعد التحميل.')}{' '}</Notice>
        ) : (
          <EmptyState
            title={t('تعذّرت قراءة الحسابات')}
            body={accounts.error.message}
            action={
              <Button variant="secondary" onClick={() => void accounts.refetch()}>
                {' '}{t('أعد المحاولة')}{' '}</Button>
            }
          />
        )
      ) : accounts.isPending ? (
        <RowsSkeleton rows={6} />
      ) : rows.length === 0 ? (
        <EmptyState
          title={t('لا يوجد حساب مطابق')}
          body={
            search.trim() !== '' || role !== '' || status !== ''
              ? t('لا يوجد شيء مطابقة للبحث والفلتر. امسحهم تشوف كل الحسابات.')
              : t('دالة الحسابات رجعت فاضية، يعني لا يوجد بروفايلات على المنصة خالص.')
          }
        />
      ) : (
        <>
          <div className="table-frame reveal">
            <div className="overflow-x-auto">
              <table className="data-table min-w-[54rem]">
                <thead>
                  <tr className="border-b border-hairline text-[10px] uppercase tracking-[0.14em] text-fg-dim">
                    <th className="px-4 py-3 font-semibold">{t('الحساب')}</th>
                    <th className="px-4 py-3 font-semibold">{t('الصلاحية')}</th>
                    <th className="px-4 py-3 font-semibold">{t('الحالة')}</th>
                    <th className="px-4 py-3 font-semibold">{t('انضم')}</th>
                    <th className="num px-4 py-3 text-end font-semibold">{t('الاشتراكات النشطة')}</th>
                    <th className="num px-4 py-3 text-end font-semibold">{t('تغيير')}</th>
                  </tr>
                </thead>
                <tbody>
                  {rows.map((account) => {
                    const self = account.id === identity.userId;
                    const busy = change.isPending && change.variables?.id === account.id;
                    const label = account.fullName?.trim() || account.email || 'this account';
                    return (
                      <Fragment key={account.id}>
                        <tr className="border-b border-hairline/60 transition-colors last:border-0 hover:bg-white/[0.02]">
                          <td className="px-4 py-3">
                            <div className="flex items-center gap-2.5">
                              <Avatar name={account.fullName ?? account.email ?? '?'} src={account.avatarUrl} size={28} />
                              <div className="min-w-0">
                                <p className="flex items-center gap-2 truncate text-[13px] text-fg">
                                  {account.fullName?.trim() || t('لا يوجد اسم على البروفايل')}
                                  {self ? <span className="text-[10px] font-semibold uppercase tracking-wide text-red">{t('أنت')}</span> : null}
                                </p>
                                <p className="truncate text-[11px] text-fg-dim">{account.email ?? t('لا يوجد بريد على الحساب')}</p>
                              </div>
                            </div>
                          </td>
                          <td className="px-4 py-3">
                            <Badge tone={ROLE_TONE[account.role]}>{ROLE_LABELS[account.role]}</Badge>
                            {account.role === 'coach' && account.coachListed === false ? (
                              <span className="ms-2 text-[10px] text-fg-dim">{t('غير مدرج')}</span>
                            ) : null}
                          </td>
                          <td className="px-4 py-3">
                            <Badge tone={STATUS_TONE[account.status]}>{STATUS_LABELS[account.status]}</Badge>
                          </td>
                          <td className="px-4 py-3 text-[12px] text-fg-secondary">{formatDay(account.createdAt)}</td>
                          <td className="num px-4 py-3 text-end text-[12px] text-fg-secondary">{account.activeSubscriptions}</td>
                          <td className="px-4 py-3">
                            {self ? (
                              <span className="block text-end text-[11px] text-fg-dim">{t('حسابك أنت')}</span>
                            ) : (
                              <div className="flex items-center justify-end gap-1.5">
                                <select
                                  aria-label={tt`صلاحية حساب ${label}`}
                                  value={account.role}
                                  disabled={busy}
                                  onChange={(event) => {
                                    const next = event.target.value as Role;
                                    if (next === account.role) return;
                                    setPending({ kind: 'role', id: account.id, name: label, role: next });
                                  }}
                                  className="rounded-lg border border-hairline bg-surface px-2 py-1.5 text-[12px] text-fg-secondary hover:text-fg focus:border-red/50 focus:outline-none"
                                >
                                  {ROLES.map((value) => (
                                    <option key={value} value={value}>
                                      {ROLE_LABELS[value]}
                                    </option>
                                  ))}
                                </select>
                                <Button
                                  size="sm"
                                  variant="secondary"
                                  disabled={busy}
                                  onClick={() =>
                                    setPending({
                                      kind: 'status',
                                      id: account.id,
                                      name: label,
                                      suspend: account.status === 'active',
                                    })
                                  }
                                >
                                  {account.status === 'active' ? t('إيقاف') : t('استعادة')}
                                </Button>
                              </div>
                            )}
                          </td>
                        </tr>
                        {pending?.id === account.id ? (
                          <tr className="border-b border-hairline/60 bg-white/[0.03] last:border-0">
                            <td colSpan={6} className="px-4 py-3">
                              <div className="flex flex-wrap items-center gap-3">
                                <p className="text-[12px] text-fg-secondary">
                                  {pending.kind === 'role'
                                    ? tt`تغيير صلاحية ${pending.name} من ${ROLE_LABELS[account.role]} إلى ${ROLE_LABELS[pending.role]}؟`
                                    : pending.suspend
                                      ? tt`إيقاف ${pending.name}؟ الدخول الجاي بيترفض لحد ما الحساب يترجع.`
                                      : tt`استعادة ${pending.name}؟ الحساب يقدر يدخل تاني.`}
                                </p>
                                <Button size="sm" loading={busy} onClick={() => change.mutate(pending)}>
                                  {pending.kind === 'role' ? t('تغيير الصلاحية') : pending.suspend ? t('إيقاف') : t('استعادة')}
                                </Button>
                                <Button size="sm" variant="secondary" disabled={busy} onClick={() => setPending(null)}>
                                  {' '}{t('إلغاء')}{' '}</Button>
                              </div>
                            </td>
                          </tr>
                        ) : null}
                      </Fragment>
                    );
                  })}
                </tbody>
              </table>
            </div>
          </div>

          <Pagination
            page={page}
            pageSize={PEOPLE_PAGE_SIZE}
            total={accounts.data.total}
            onPage={setPage}
            kind="account"
          />
        </>
      )}
    </div>
  );
}
