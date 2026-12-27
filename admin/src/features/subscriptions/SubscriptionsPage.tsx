import { useState } from 'react';
import { useQuery } from '@tanstack/react-query';
import { Link } from 'react-router-dom';
import { listMemberships, type Membership, type MembershipKind } from '../../data/memberships';
import { formatCents } from '../../domain/money';
import { periodLabel, SUBSCRIPTION_STATUS_LABELS } from '../../domain/subscription';
import { formatDay } from '../../lib/format';
import { counted } from '../../lib/arabic';
import { Badge } from '../../ui/Badge';
import { Button } from '../../ui/Button';
import { Card, CardHeader } from '../../ui/Card';
import { EmptyState } from '../../ui/EmptyState';
import { ScreenHeader } from '../../ui/ScreenHeader';
import { SearchInput } from '../../ui/SearchInput';
import { Skeleton } from '../../ui/Skeleton';
import { useDebounced } from '../../lib/useDebounced';
import { t } from '../../lib/copy';

const KINDS: { value: MembershipKind | ''; label: string }[] = [
  { value: '', get label() { return t('كل الأنواع'); } },
  { value: 'coach', get label() { return t('مع مدرب'); } },
  { value: 'platform', get label() { return t('خطة المنصة'); } },
  { value: 'trial', get label() { return t('تجربة'); } },
];

const KIND_LABELS: Record<MembershipKind, string> = {
  get coach() {
    return t('مع مدرب');
  },
  get platform() {
    return t('خطة المنصة');
  },
  get trial() {
    return t('تجربة');
  },
};

/**
 * A kind is not a state. Every kind wears the quiet pill: red belongs to a row
 * that is rejected or expired, and a page where every row shouts reads as a page
 * full of errors.
 */
const KIND_TONE: Record<MembershipKind, 'neutral' | 'red' | 'green' | 'gold'> = {
  coach: 'neutral',
  platform: 'neutral',
  trial: 'neutral',
};

const statusTone = (status: string): 'neutral' | 'red' | 'green' | 'gold' => {
  switch (status) {
    case 'active':
      return 'green';
    case 'pending':
    case 'past_due':
      return 'gold';
    case 'rejected':
      return 'red';
    default:
      return 'neutral';
  }
};

const statusLabel = (status: string): string =>
  (SUBSCRIPTION_STATUS_LABELS as Record<string, string>)[status] ?? status;

/**
 * Every membership on the platform, in one list.
 *
 * A client reaches the platform three ways: he subscribes to a coach, he buys a
 * plan of the platform's own when he has no coach, or he is on the free trial
 * that comes before either. The three used to be spread over three screens and
 * two of them were invisible. Here they answer one shape: who, on what, for how
 * much, in which state, over which period.
 */
export default function SubscriptionsPage() {
  const [kind, setKind] = useState<MembershipKind | ''>('');
  const [search, setSearch] = useState('');
  const debounced = useDebounced(search, 250);

  const memberships = useQuery({
    queryKey: ['memberships', kind],
    queryFn: () => listMemberships(kind === '' ? null : kind),
  });

  const term = debounced.trim().toLowerCase();
  const rows = (memberships.data ?? []).filter((row) =>
    term === ''
      ? true
      : `${row.clientName ?? ''} ${row.coachName ?? ''} ${row.planName ?? ''}`.toLowerCase().includes(term),
  );

  return (
    <div className="space-y-6">
      <ScreenHeader
        eyebrow={t('الاشتراكات')}
        title={t('الاشتراكات')}
        subtitle={t('كل اشتراك على المنصة في قايمة واحدة: عميل مع مدرب، عميل على خطة المنصة، وتجربة مجانية — بالحالة والفترة.')}
      />

      <Card>
        <CardHeader
          label={t('القائمة')}
          action={<span className="num text-[11px] text-fg-dim">{counted(rows.length, 'subscription')}</span>}
        />

        <div className="flex flex-wrap items-center gap-2 px-5 pt-3">
          <div className="flex flex-nowrap gap-1 overflow-x-auto">
            {KINDS.map((option) => (
              <button
                key={option.label}
                type="button"
                onClick={() => setKind(option.value)}
                aria-pressed={kind === option.value}
                className="chip"
              >
                {option.label}
              </button>
            ))}
          </div>
          <div className="ms-auto w-full sm:w-64">
            <SearchInput
              value={search}
              onChange={setSearch}
              label={t('ابحث في الاشتراكات')}
              placeholder={t('ابحث باسم العميل أو المدرب أو الخطة')}
            />
          </div>
        </div>

        <div className="px-5 pb-5 pt-3">
          {memberships.isPending ? (
            <div className="space-y-1.5">
              {Array.from({ length: 5 }, (_, index) => (
                <Skeleton key={index} className="h-12 w-full rounded-inner" />
              ))}
            </div>
          ) : memberships.error ? (
            <EmptyState
              icon="alert"
              title={t('تعذّرت قراءة الاشتراكات')}
              body={String(memberships.error)}
              action={
                <Button variant="secondary" onClick={() => void memberships.refetch()}>
                  {t('أعد المحاولة')}
                </Button>
              }
            />
          ) : rows.length === 0 ? (
            <EmptyState
              icon="calendar"
              title={t('لا يوجد اشتراك في الفلتر ده')}
              body={t('جرّب «كل الأنواع»، أو اطّلع على صفحة الخطط لتعرف الخطط المعروضة دلوقتي.')}
            />
          ) : (
            <div className="table-frame">
              <table className="data-table">
                <thead>
                  <tr>
                    <th>{t('العميل')}</th>
                    <th>{t('النوع')}</th>
                    <th>{t('المدرب')}</th>
                    <th>{t('الخطة')}</th>
                    <th>{t('القيمة')}</th>
                    <th>{t('الحالة')}</th>
                    <th>{t('الفترة')}</th>
                  </tr>
                </thead>
                <tbody>
                  {rows.map((row) => (
                    <tr key={`${row.kind}-${row.id}`}>
                      <td>
                        {row.clientId ? (
                          <Link to={`/clients/${row.clientId}`} className="font-medium text-fg hover:text-red">
                            {row.clientName ?? t('من غير اسم')}
                          </Link>
                        ) : (
                          <span className="text-fg-dim">{t('من غير اسم')}</span>
                        )}
                      </td>
                      <td>
                        <Badge tone={KIND_TONE[row.kind]}>{KIND_LABELS[row.kind]}</Badge>
                      </td>
                      <td className="text-fg-secondary">
                        {row.coachId ? (
                          <Link to={`/coaches/${row.coachId}`} className="hover:text-fg">
                            {row.coachName ?? t('مدرب من غير اسم')}
                          </Link>
                        ) : (
                          <span className="text-fg-dim">—</span>
                        )}
                      </td>
                      <td className="text-fg-secondary">{row.planName ?? <span className="text-fg-dim">—</span>}</td>
                      <td className="num whitespace-nowrap text-fg-secondary">
                        {row.priceCents === null ? '—' : formatCents(row.priceCents, row.currency)}
                      </td>
                      <td>
                        <Badge tone={statusTone(row.status)}>{statusLabel(row.status)}</Badge>
                      </td>
                      <td className="whitespace-nowrap text-fg-dim">
                        <Period row={row} />
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          )}
        </div>
      </Card>
    </div>
  );
}

/** When it started, when it ends, and how much of it is left. */
function Period({ row }: { row: Membership }) {
  if (!row.startedAt && !row.periodEnd) return <span>—</span>;
  const start = row.startedAt ? formatDay(row.startedAt.slice(0, 10)) : null;
  const end = row.periodEnd ? formatDay(row.periodEnd.slice(0, 10)) : null;
  return (
    <div className="leading-snug">
      <p>{start ?? '—'} ← {end ?? t('مفتوح')}</p>
      {row.status === 'active' ? <p className="text-[11px] text-fg-dim">{periodLabel(row.periodEnd)}</p> : null}
    </div>
  );
}
