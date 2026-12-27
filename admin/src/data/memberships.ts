import { api } from '../lib/api';

/** Which of the three ways a client can be on the platform. */
export type MembershipKind = 'coach' | 'platform' | 'trial';

export interface Membership {
  id: string;
  kind: MembershipKind;
  status: string;
  startedAt: string | null;
  periodEnd: string | null;
  planName: string | null;
  priceCents: number | null;
  currency: string | null;
  intervalMonths: number | null;
  clientId: string | null;
  clientName: string | null;
  coachId: string | null;
  coachName: string | null;
  commissionPercent: number | null;
}

interface ApiMembership {
  kind: MembershipKind;
  id: string;
  status: string;
  started_at: string | null;
  current_period_end: string | null;
  plan_name: string | null;
  price_cents: string | number | null;
  currency: string | null;
  interval_months: number | null;
  client_id: string | null;
  client_name: string | null;
  coach_id: string | null;
  coach_name: string | null;
  commission_percent: string | number | null;
}

const numberOrNull = (value: string | number | null): number | null =>
  value === null || value === undefined || value === '' ? null : Number(value);

/**
 * Every membership, in one list, from the API.
 *
 * The three streams answer one shape, so the console reads them once. The API
 * decides what an admin may see; nothing here filters by role.
 */
export async function listMemberships(kind: MembershipKind | null): Promise<Membership[]> {
  const query = new URLSearchParams({ limit: '200' });
  if (kind) query.set('kind', kind);
  const data = await api.get<{ items: ApiMembership[] }>(`/api/v1/admin/memberships?${query.toString()}`);
  return data.items.map((row) => ({
    id: row.id,
    kind: row.kind,
    status: row.status,
    startedAt: row.started_at,
    periodEnd: row.current_period_end,
    planName: row.plan_name,
    priceCents: numberOrNull(row.price_cents),
    currency: row.currency,
    intervalMonths: numberOrNull(row.interval_months),
    clientId: row.client_id,
    clientName: row.client_name,
    coachId: row.coach_id,
    coachName: row.coach_name,
    commissionPercent: numberOrNull(row.commission_percent),
  }));
}
