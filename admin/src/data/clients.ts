import type { AdminClientRow } from '../domain/client';
import type { SubscriptionStatus } from '../lib/database.types';
import { api } from '../lib/api';
import { t } from '../lib/copy';

export const CLIENTS_PAGE_SIZE = 20;

export interface ClientPage {
  rows: AdminClientRow[];
  total: number;
  /** True when clients exist but none carries a subscription row. */
  subscriptionsLookBlocked: boolean;
}

interface ApiAccount {
  id: string;
  full_name: string | null;
  avatar_url: string | null;
  created_at: string;
  subscription_status: SubscriptionStatus | null;
  plan_name: string | null;
  coach_name: string | null;
  goal: string | null;
}

/**
 * The client list, from the API.
 *
 * The account read already carries the newest subscription, the plan and the
 * coach. The search, the coach filter and the paging all happen on the server:
 * asking for one page of a filtered set is what keeps the list honest once the
 * club has more clients than one request can carry.
 */
export async function listClients(params: {
  search: string;
  page: number;
  /** One coach's clients, or null for every client. */
  coachId?: string | null;
}): Promise<ClientPage> {
  const query = new URLSearchParams({
    role: 'client',
    page: String(params.page + 1),
    limit: String(CLIENTS_PAGE_SIZE),
  });
  const term = params.search.trim();
  if (term.length > 0) query.set('q', term);
  if (params.coachId) query.set('coach_id', params.coachId);

  const accounts = await api.get<{ items: ApiAccount[]; total: number }>(
    `/api/v1/admin/users?${query.toString()}`,
  );

  const rows: AdminClientRow[] = accounts.items.map((row) => ({
    id: row.id,
    name: row.full_name?.trim() || t('بلا اسم'),
    avatarUrl: row.avatar_url ?? null,
    coachName: row.coach_name,
    subscriptionStatus: row.subscription_status,
    planName: row.plan_name,
    goal: (row.goal as AdminClientRow['goal']) ?? null,
    goalComplete: Boolean(row.goal),
    joinedAt: row.created_at,
  }));

  return {
    rows,
    total: accounts.total,
    subscriptionsLookBlocked: rows.length > 0 && rows.every((row) => row.subscriptionStatus === null),
  };
}
