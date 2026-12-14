import { supabase } from '../lib/supabase';
import type { AccountPage } from '../domain/account';
import type { AccountStatus, Role } from '../lib/database.types';

export const PEOPLE_PAGE_SIZE = 20;

type AccountRow = {
  id: string;
  full_name: string | null;
  email: string | null;
  phone: string | null;
  role: Role;
  status: AccountStatus;
  created_at: string;
  coach_listed: boolean | null;
  active_subscriptions: number;
  total_count: number;
};

/**
 * Every account, with its email.
 *
 * Email lives in auth.users, which the publishable key cannot read, so this goes
 * through `admin_accounts()` in 23-admin-people.sql. That function checks
 * is_admin() itself: the screen is not the security boundary.
 */
export async function listAccounts(params: {
  search: string;
  role: Role | null;
  status: AccountStatus | null;
  page: number;
}): Promise<AccountPage> {
  const { data, error } = await supabase().rpc('admin_accounts', {
    p_search: params.search.trim() === '' ? null : params.search.trim(),
    p_role: params.role,
    p_status: params.status,
    p_limit: PEOPLE_PAGE_SIZE,
    p_offset: params.page * PEOPLE_PAGE_SIZE,
  });
  if (error) throw new Error(error.message);

  const rows = (data ?? []) as AccountRow[];
  return {
    total: rows.length > 0 ? Number(rows[0].total_count) : 0,
    rows: rows.map((row) => ({
      id: row.id,
      fullName: row.full_name,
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

/** Change one account's role. The guardrails (self, last admin) are in the function. */
export async function setAccountRole(userId: string, role: Role): Promise<void> {
  const { error } = await supabase().rpc('admin_set_role', { p_user: userId, p_role: role });
  if (error) throw new Error(error.message);
}

/** Suspend or restore one account. Suspending also bans the next sign-in. */
export async function setAccountStatus(userId: string, suspended: boolean): Promise<void> {
  const { error } = await supabase().rpc('admin_set_status', { p_user: userId, p_suspended: suspended });
  if (error) throw new Error(error.message);
}
