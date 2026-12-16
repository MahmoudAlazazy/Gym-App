import type { CoachRow } from '../domain/coach';
import { api } from '../lib/api';

export const COACHES_PAGE_SIZE = 20;

export interface CoachPage {
  rows: CoachRow[];
  total: number;
  /** True when the earnings read did not come back, so a zero is never invented. */
  earningsUnavailable: boolean;
}

interface ApiCoach {
  user_id: string;
  display_name: string | null;
  full_name: string | null;
  avatar_url: string | null;
  headline: string | null;
  city: string | null;
  is_listed: boolean;
  applied_at: string | null;
  clients_count: number | null;
  active_clients: number | null;
  rating: string | number | null;
  reviews_count: number | null;
}

interface ApiEarning {
  coach_id: string;
  gross_cents: string | number;
  currency: string;
  payments: number;
}

/**
 * The coach list, from the API.
 *
 * The API returns every coach in one read and the earnings read separately, so a
 * failure on the money side never hides the people: the rows still render and
 * the money column says it is unavailable.
 */
export async function listCoaches(params: { search: string; page: number }): Promise<CoachPage> {
  const coaches = await api.get<{ items: ApiCoach[] }>('/api/v1/admin/coaches');

  let earningsUnavailable = false;
  let earnings: ApiEarning[] = [];
  try {
    earnings = (await api.get<{ items: ApiEarning[] }>('/api/v1/admin/coach-earnings')).items;
  } catch {
    earningsUnavailable = true;
  }
  const byCoach = new Map(earnings.map((row) => [row.coach_id, row]));

  const term = params.search.trim().toLowerCase();
  const rows: CoachRow[] = coaches.items
    .map((row) => {
      const money = byCoach.get(row.user_id);
      return {
        id: row.user_id,
        name: row.display_name?.trim() || row.full_name?.trim() || 'Unnamed coach',
        avatarUrl: row.avatar_url ?? null,
        headline: row.headline,
        city: row.city,
        isListed: row.is_listed,
        appliedAt: row.applied_at,
        clientsCount: Number(row.active_clients ?? row.clients_count ?? 0),
        rating: Number(row.rating ?? 0),
        reviewsCount: row.reviews_count ?? 0,
        grossCents: money ? Number(money.gross_cents) : null,
        currency: money ? money.currency : null,
        paymentCount: money ? Number(money.payments) : null,
      };
    })
    .filter(
      (row) =>
        term.length === 0 ||
        row.name.toLowerCase().includes(term) ||
        (row.headline ?? '').toLowerCase().includes(term) ||
        (row.city ?? '').toLowerCase().includes(term),
    )
    .sort((a, b) => b.clientsCount - a.clientsCount);

  const from = params.page * COACHES_PAGE_SIZE;
  return { rows: rows.slice(from, from + COACHES_PAGE_SIZE), total: rows.length, earningsUnavailable };
}

/** The coaches as a picker needs them: an id and the name a person reads. */
export interface CoachOption {
  id: string;
  name: string;
}

/**
 * Every coach, for a filter's options.
 *
 * Same read as the list, without the earnings call: a filter needs names, not
 * money, and one failing money read must not empty the picker.
 */
export async function listCoachOptions(): Promise<CoachOption[]> {
  const coaches = await api.get<{ items: ApiCoach[] }>('/api/v1/admin/coaches');
  return coaches.items
    .map((row) => ({
      id: row.user_id,
      name: row.display_name?.trim() || row.full_name?.trim() || 'Unnamed coach',
    }))
    .sort((a, b) => a.name.localeCompare(b.name, 'ar'));
}
