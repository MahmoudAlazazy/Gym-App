import type { AdminClientRow } from '../domain/client';
import type { SubscriptionStatus } from '../lib/database.types';
import { api } from '../lib/api';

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
 * coach, so one request fills the table and the search and paging happen over
 * that answer.
 */
export async function listClients(params: { search: string; page: number }): Promise<ClientPage> {
  const accounts = await api.get<{ items: ApiAccount[]; total: number }>(
    '/api/v1/admin/users?role=client&limit=100',
  );

  const term = params.search.trim().toLowerCase();
  const rows: AdminClientRow[] = accounts.items
    .map((row) => ({
      id: row.id,
      name: row.full_name?.trim() || 'Unnamed',
      avatarUrl: row.avatar_url ?? null,
      coachName: row.coach_name,
      subscriptionStatus: row.subscription_status,
      planName: row.plan_name,
      goal: (row.goal as AdminClientRow['goal']) ?? null,
      goalComplete: Boolean(row.goal),
      joinedAt: row.created_at,
    }))
    .filter((row) => term.length === 0 || row.name.toLowerCase().includes(term))
    .sort((a, b) => (a.joinedAt < b.joinedAt ? 1 : -1));

  const from = params.page * CLIENTS_PAGE_SIZE;
  return {
    rows: rows.slice(from, from + CLIENTS_PAGE_SIZE),
    total: rows.length,
    subscriptionsLookBlocked: rows.length > 0 && rows.every((row) => row.subscriptionStatus === null),
  };
}
