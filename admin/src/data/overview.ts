import type { AdminClientRow } from '../domain/client';
import { api } from '../lib/api';
import { t } from '../lib/copy';
import { listClients } from './clients';
import { earningsByCoach } from './money';

/** A list: rows, or the reason it could not be read. Never a silent empty. */
export type Read<T> = { state: 'ok'; rows: T[] } | { state: 'unreadable'; reason: string };

/** One month of paid money, as the overview read returns it. */
export interface MonthPoint {
  /** "2026-12" */
  month: string;
  grossCents: number;
  currency: string;
  paymentCount: number;
}

/** A coach's earnings against the club's top earner. */
export interface CoachStanding {
  coachId: string;
  name: string;
  avatarUrl: string | null;
  grossCents: number;
  currency: string;
  /** The share of the top earner's gross: 100 for the leader, never above it. */
  sharePercent: number;
}

export interface OverviewData {
  clients: number;
  coaches: number;
  activeSubscriptions: number;
  pendingSubscriptions: number;
  /** True when clients exist but no subscription row came back. */
  subscriptionsLookBlocked: boolean;
  /** The months the API returned, oldest first. */
  months: MonthPoint[];
  /** The newest clients, as the API orders them: newest first. */
  members: Read<AdminClientRow>;
  /** The coaches who took money, highest first. */
  standing: Read<CoachStanding>;
}

const MEMBERS = 5;
const STANDING = 3;

/** The API books money in EGP unless a row says otherwise. */
const CURRENCY = 'EGP';

interface ApiOverview {
  users: { total: number; clients: number; coaches: number; suspended: number };
  subscriptions: { pending: number; active: number };
  receipts: { waiting: number };
  coaches_clients: number;
  signups: { week: string; total: number }[];
  revenue: { month: string; gross_cents: number | string; payments: number }[];
}

interface ApiCoach {
  user_id: string;
  avatar_url: string | null;
}

/**
 * The newest clients.
 *
 * The list read orders by account age on the server, so the first page already
 * holds the newest people: the screen asks for one page and takes the first
 * five, rather than paging the whole club to sort it here.
 */
async function readMembers(): Promise<Read<AdminClientRow>> {
  try {
    const page = await listClients({ search: '', page: 0 });
    return { state: 'ok', rows: page.rows.slice(0, MEMBERS) };
  } catch (error) {
    return { state: 'unreadable', reason: `${t('تعذّرت قراءة العملاء')}: ${(error as Error).message}` };
  }
}

/**
 * Coach photos, keyed by coach id.
 *
 * The earnings read carries money, not faces, so the photos come from the coach
 * list. A failed photo read leaves every face null: a name without a photo is
 * honest, an invented face is not.
 */
async function readCoachPhotos(): Promise<Map<string, string | null>> {
  try {
    const data = await api.get<{ items: ApiCoach[] }>('/api/v1/admin/coaches');
    return new Map(data.items.map((row) => [row.user_id, row.avatar_url ?? null]));
  } catch {
    return new Map();
  }
}

/** The coaches who took money, measured against the one who took the most. */
async function readStanding(): Promise<Read<CoachStanding>> {
  const earnings = await earningsByCoach();
  if (earnings.unavailable) {
    return { state: 'unreadable', reason: t('قراءة إيرادات المدربين لم ترجع، فلا يمكن ترتيبهم.') };
  }
  const paid = earnings.rows
    .filter((row) => row.grossCents > 0)
    .sort((a, b) => b.grossCents - a.grossCents)
    .slice(0, STANDING);
  if (paid.length === 0) return { state: 'ok', rows: [] };

  const top = paid[0].grossCents;
  const photos = await readCoachPhotos();
  return {
    state: 'ok',
    rows: paid.map((row) => ({
      coachId: row.coachId,
      name: row.name,
      avatarUrl: photos.get(row.coachId) ?? null,
      grossCents: row.grossCents,
      currency: row.currency,
      sharePercent: Math.round((row.grossCents / top) * 100),
    })),
  };
}

/** The dashboard: the API's own overview read, plus the newest people and the coaches' money. */
export async function loadOverview(): Promise<OverviewData> {
  const data = await api.get<ApiOverview>('/api/v1/admin/overview');
  const [members, standing] = await Promise.all([readMembers(), readStanding()]);

  return {
    clients: data.users.clients,
    coaches: data.users.coaches,
    activeSubscriptions: data.subscriptions.active,
    pendingSubscriptions: data.subscriptions.pending,
    subscriptionsLookBlocked: data.subscriptions.active === 0 && data.users.clients > 0,
    months: [...data.revenue]
      .map((row) => ({
        month: row.month,
        grossCents: Number(row.gross_cents),
        currency: CURRENCY,
        paymentCount: row.payments,
      }))
      .sort((a, b) => a.month.localeCompare(b.month)),
    members,
    standing,
  };
}
