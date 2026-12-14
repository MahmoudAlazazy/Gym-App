import { useState } from 'react';
import { keepPreviousData, useQuery } from '@tanstack/react-query';
import { CLIENTS_PAGE_SIZE, listClients } from '../../data/clients';
import { GOAL_LABELS } from '../../domain/client';
import { formatDay } from '../../lib/format';
import { useDebounced } from '../../lib/useDebounced';
import { Badge } from '../../ui/Badge';
import { Button } from '../../ui/Button';
import { EmptyState } from '../../ui/EmptyState';
import { Notice } from '../../ui/Notice';
import { Pagination } from '../../ui/Pagination';
import { ScreenHeader } from '../../ui/ScreenHeader';
import { SearchInput } from '../../ui/SearchInput';
import { RowsSkeleton } from '../../ui/Skeleton';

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
        eyebrow="Clients"
        title="Every client"
        subtitle={
          clients.data
            ? `${clients.data.total} ${clients.data.total === 1 ? 'account' : 'accounts'} with role client, newest first.`
            : 'Loading the client accounts.'
        }
      />

      <div className="max-w-sm">
        <SearchInput
          label="Search clients by name"
          value={search}
          onChange={(value) => {
            setSearch(value);
            setPage(0);
          }}
          placeholder="Search by name"
        />
      </div>

      {clients.data?.subscriptionsLookBlocked ? (
        <Notice tone="warn" title="Subscriptions look hidden, not empty">
          Every client on this page shows no subscription at all. That is what a missing admin read policy looks like: the rows exist, this
          account cannot see them. Run <code className="rounded bg-white/5 px-1.5 py-0.5">supabase/19-admin-console.sql</code>.
        </Notice>
      ) : null}

      {clients.isError ? (
        <EmptyState
          title="Could not load the clients"
          body={clients.error.message}
          action={<Button variant="secondary" onClick={() => void clients.refetch()}>Try again</Button>}
        />
      ) : clients.isPending ? (
        <RowsSkeleton />
      ) : clients.data.rows.length === 0 ? (
        <EmptyState
          title={debounced ? 'No client with that name' : 'No client accounts yet'}
          body={
            debounced
              ? `Nobody matches "${debounced}".`
              : 'Every account starts as a client: the app creates the profile row on sign-up. If accounts exist and this list is empty, the admin read policy is missing.'
          }
        />
      ) : (
        <>
          <div className="overflow-hidden rounded-[20px] border border-hairline">
            <table className="w-full border-collapse text-left text-[13px]">
              <thead>
                <tr className="border-b border-hairline bg-white/[0.02]">
                  <th className="px-4 py-3 font-semibold text-fg-secondary">Client</th>
                  <th className="px-4 py-3 font-semibold text-fg-secondary">Coach</th>
                  <th className="px-4 py-3 font-semibold text-fg-secondary">Subscription</th>
                  <th className="px-4 py-3 font-semibold text-fg-secondary">Goal</th>
                  <th className="px-4 py-3 text-right font-semibold text-fg-secondary">Joined</th>
                </tr>
              </thead>
              <tbody>
                {clients.data.rows.map((client) => (
                  <tr key={client.id} className="border-b border-hairline last:border-b-0">
                    <td className="px-4 py-3 font-medium text-fg">{client.name}</td>
                    <td className="px-4 py-3 text-fg-secondary">{client.coachName ?? <span className="text-fg-dim">none</span>}</td>
                    <td className="px-4 py-3">
                      {client.subscriptionStatus ? (
                        <span className="flex items-center gap-2">
                          <Badge tone={STATUS_TONE[client.subscriptionStatus]}>{client.subscriptionStatus.replace('_', ' ')}</Badge>
                          {client.planName ? <span className="text-[11px] text-fg-dim">{client.planName}</span> : null}
                        </span>
                      ) : (
                        <span className="text-[11px] text-fg-dim">no subscription</span>
                      )}
                    </td>
                    <td className="px-4 py-3 text-fg-secondary">
                      {client.goal ? (
                        <span>
                          {GOAL_LABELS[client.goal]}
                          {client.goalComplete ? '' : <span className="text-[11px] text-gold"> (draft)</span>}
                        </span>
                      ) : (
                        <span className="text-[11px] text-fg-dim">no answers</span>
                      )}
                    </td>
                    <td className="px-4 py-3 text-right text-[11px] text-fg-dim">{formatDay(client.joinedAt)}</td>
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
            noun={clients.data.total === 1 ? 'client' : 'clients'}
          />
        </>
      )}
    </div>
  );
}
