import type { CoachRow } from '../domain/coach';
import { supabase } from '../lib/supabase';

export const COACHES_PAGE_SIZE = 20;

export interface CoachPage {
  rows: CoachRow[];
  total: number;
  /** True when the earnings view is not on the project yet. */
  earningsUnavailable: boolean;
}

/** Coach names live on coaches.display_name, with profiles.full_name as the older fallback. */
async function namesFor(ids: string[], fromCoaches: Map<string, string | null>): Promise<Map<string, string>> {
  const missing = ids.filter((id) => !fromCoaches.get(id));
  const names = new Map<string, string>();
  for (const [id, name] of fromCoaches) {
    if (name) names.set(id, name);
  }
  if (missing.length === 0) return names;

  const { data, error } = await supabase().from('profiles').select('id, full_name').in('id', missing);
  if (error) throw new Error(error.message);
  for (const profile of data ?? []) {
    if (profile.full_name) names.set(profile.id, profile.full_name);
  }
  return names;
}

export async function listCoaches(params: { search: string; page: number }): Promise<CoachPage> {
  const from = params.page * COACHES_PAGE_SIZE;
  let query = supabase()
    .from('coaches')
    .select('id, display_name, headline, city, is_listed, applied_at, clients_count, rating, reviews_count', {
      count: 'exact',
    })
    .order('clients_count', { ascending: false })
    .range(from, from + COACHES_PAGE_SIZE - 1);

  const term = params.search.trim();
  if (term.length > 0) query = query.ilike('display_name', `%${term}%`);

  const { data, error, count } = await query;
  if (error) throw new Error(error.message);
  if (!data || data.length === 0) return { rows: [], total: count ?? 0, earningsUnavailable: false };

  const ids = data.map((row) => row.id);
  const [names, earnings] = await Promise.all([
    namesFor(ids, new Map(data.map((row) => [row.id, row.display_name]))),
    supabase().from('coach_earnings').select('coach_id, gross_cents, currency, payment_count').in('coach_id', ids),
  ]);

  const earningsUnavailable = Boolean(earnings.error);
  const byCoach = new Map(
    (earnings.data ?? []).map((row) => [
      row.coach_id,
      { grossCents: Number(row.gross_cents), currency: row.currency, paymentCount: row.payment_count },
    ]),
  );

  return {
    rows: data.map((row) => {
      const money = byCoach.get(row.id);
      return {
        id: row.id,
        name: names.get(row.id) ?? 'Unnamed coach',
        headline: row.headline,
        city: row.city,
        isListed: row.is_listed,
        appliedAt: row.applied_at,
        clientsCount: row.clients_count,
        rating: Number(row.rating),
        reviewsCount: row.reviews_count,
        grossCents: money ? money.grossCents : null,
        currency: money ? money.currency : null,
        paymentCount: money ? money.paymentCount : null,
      };
    }),
    total: count ?? data.length,
    earningsUnavailable,
  };
}
