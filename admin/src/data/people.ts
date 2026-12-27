import type { AccountPage } from '../domain/account';
import type { AccountStatus, Role } from '../lib/database.types';
import { api } from '../lib/api';

export const PEOPLE_PAGE_SIZE = 20;

interface ApiAccount {
  id: string;
  full_name: string | null;
  avatar_url: string | null;
  email: string | null;
  phone: string | null;
  role: Role;
  status: AccountStatus;
  created_at: string;
  coach_listed: boolean | null;
  active_subscriptions: number | null;
}

/**
 * Every account, from the API.
 *
 * The API already holds the email, so there is no second authority to read and
 * no database function to call: the admin token is the whole permission.
 */
export async function listAccounts(params: {
  search: string;
  role: Role | null;
  status: AccountStatus | null;
  page: number;
}): Promise<AccountPage> {
  const query = new URLSearchParams();
  if (params.search.trim() !== '') query.set('q', params.search.trim());
  if (params.role) query.set('role', params.role);
  if (params.status) query.set('status', params.status);
  query.set('page', String(params.page + 1));
  query.set('limit', String(PEOPLE_PAGE_SIZE));

  const page = await api.get<{ items: ApiAccount[]; total: number }>(`/api/v1/admin/users?${query.toString()}`);
  return {
    total: page.total,
    rows: page.items.map((row) => ({
      id: row.id,
      fullName: row.full_name,
      avatarUrl: row.avatar_url ?? null,
      email: row.email,
      phone: row.phone,
      role: row.role,
      status: row.status,
      createdAt: row.created_at,
      coachListed: row.coach_listed,
      activeSubscriptions: Number(row.active_subscriptions ?? 0),
    })),
  };
}

/** Change one account's role. The API refuses what the console must not do. */
export async function setAccountRole(userId: string, role: Role): Promise<void> {
  await api.patch(`/api/v1/admin/users/${userId}`, { role });
}

/** Suspend or reinstate one account. A suspended account is refused by the API itself. */
export async function setAccountStatus(userId: string, suspended: boolean): Promise<void> {
  await api.patch(`/api/v1/admin/users/${userId}`, { status: suspended ? 'suspended' : 'active' });
}
