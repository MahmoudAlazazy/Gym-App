import { supabase } from '../lib/supabase';

export interface CoachOverview {
  clients: number;
  activeSubscriptions: number;
  paidThisMonthCents: number;
  paidThisMonthCount: number;
  currency: string | null;
  plans: number;
}

/**
 * A coach's own numbers.
 *
 * Every read here is a table the policies already scope to him: his
 * subscriptions, and the payments that hang off them. Nothing is filtered in
 * this file, because a filter here would be the only thing standing between a
 * coach and another coach's money, and a filter is not a boundary.
 */
export async function coachOverview(coachId: string): Promise<CoachOverview> {
  const { data: subs, error } = await supabase()
    .from('subscriptions')
    .select('id, client_id, status, created_at')
    .eq('coach_id', coachId);
  if (error) throw new Error(error.message);

  const rows = subs ?? [];
  const clients = new Set(rows.map((row) => row.client_id)).size;
  const activeSubscriptions = rows.filter((row) => row.status === 'active').length;

  const subscriptionIds = rows.map((row) => row.id);
  const monthStart = new Date();
  monthStart.setDate(1);
  monthStart.setHours(0, 0, 0, 0);

  const [paid, plans] = await Promise.all([
    subscriptionIds.length > 0
      ? supabase()
          .from('payments')
          .select('amount_cents, currency, status, created_at')
          .in('subscription_id', subscriptionIds)
          .eq('status', 'paid')
          .gte('created_at', monthStart.toISOString())
      : Promise.resolve({ data: [], error: null }),
    supabase().from('plans').select('id').eq('coach_id', coachId),
  ]);
  if (paid.error) throw new Error(paid.error.message);
  if (plans.error) throw new Error(plans.error.message);

  const paidRows = paid.data ?? [];
  return {
    clients,
    activeSubscriptions,
    paidThisMonthCents: paidRows.reduce((total, row) => total + Number(row.amount_cents), 0),
    paidThisMonthCount: paidRows.length,
    currency: paidRows[0]?.currency ?? null,
    plans: (plans.data ?? []).length,
  };
}
