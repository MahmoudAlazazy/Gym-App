import type { CoachRow } from '../domain/coach';
import { api } from '../lib/api';
import { t } from '../lib/copy';

export const COACHES_PAGE_SIZE = 20;
/** The picker reads every coach, a page at a time, so a filter never goes stale. */
const OPTIONS_PAGE_SIZE = 200;
const OPTIONS_MAX_PAGES = 5;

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
 * The search, the order and the page all happen on the server, so the first
 * paint does not wait for every coach the club will ever have. The earnings
 * read stays separate: a failure on the money side never hides the people, and
 * the money column says it is unavailable instead of showing a zero.
 */
export async function listCoaches(params: { search: string; page: number }): Promise<CoachPage> {
  const query = new URLSearchParams({
    page: String(params.page + 1),
    limit: String(COACHES_PAGE_SIZE),
  });
  const term = params.search.trim();
  if (term.length > 0) query.set('q', term);

  const coaches = await api.get<{ items: ApiCoach[]; total: number }>(`/api/v1/admin/coaches?${query.toString()}`);

  let earningsUnavailable = false;
  let earnings: ApiEarning[] = [];
  try {
    earnings = (await api.get<{ items: ApiEarning[] }>('/api/v1/admin/coach-earnings')).items;
  } catch {
    earningsUnavailable = true;
  }
  const byCoach = new Map(earnings.map((row) => [row.coach_id, row]));

  const rows: CoachRow[] = coaches.items.map((row) => {
    const money = byCoach.get(row.user_id);
    return {
      id: row.user_id,
      name: row.display_name?.trim() || row.full_name?.trim() || t('مدرب بلا اسم'),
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
  });

  return { rows, total: coaches.total ?? coaches.items.length, earningsUnavailable };
}

/** The coaches as a picker needs them: an id and the name a person reads. */
export interface CoachOption {
  id: string;
  name: string;
}

/**
 * Every coach, for a filter's options.
 *
 * Read a page at a time until the server says there is no more, without the
 * earnings call: a filter needs names, not money, and one failing money read
 * must not empty the picker.
 */
export async function listCoachOptions(): Promise<CoachOption[]> {
  const options: CoachOption[] = [];
  for (let index = 0; index < OPTIONS_MAX_PAGES; index += 1) {
    const page = await api.get<{ items: ApiCoach[]; total: number }>(
      `/api/v1/admin/coaches?page=${index + 1}&limit=${OPTIONS_PAGE_SIZE}`,
    );
    options.push(
      ...page.items.map((row) => ({
        id: row.user_id,
        name: row.display_name?.trim() || row.full_name?.trim() || t('مدرب بلا اسم'),
      })),
    );
    if (options.length >= (page.total ?? 0) || page.items.length === 0) break;
  }
  return options.sort((a, b) => a.name.localeCompare(b.name, 'ar'));
}
