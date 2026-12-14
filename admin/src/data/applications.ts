import type { CoachApplication } from '../domain/application';
import type { ApplicationStatus } from '../lib/database.types';
import { supabase } from '../lib/supabase';

export const APPLICATIONS_PAGE_SIZE = 10;

export interface ApplicationPage {
  rows: CoachApplication[];
  total: number;
  /** Rows across every status, so an empty filtered list can be told from an unreadable table. */
  totalAll: number;
}

export async function listApplications(params: {
  status: ApplicationStatus | null;
  page: number;
}): Promise<ApplicationPage> {
  const from = params.page * APPLICATIONS_PAGE_SIZE;
  let query = supabase()
    .from('coach_applications')
    .select(
      'id, user_id, full_name, email, phone, country, date_of_birth, specialities, years_experience, certifications, bio, verification_path, status, submitted_at, reviewed_at, reviewed_by, review_note, created_at' as const,
      { count: 'exact' },
    )
    .order('submitted_at', { ascending: false, nullsFirst: false })
    .range(from, from + APPLICATIONS_PAGE_SIZE - 1);
  if (params.status) query = query.eq('status', params.status);

  const [pageResult, allResult] = await Promise.all([
    query,
    supabase().from('coach_applications').select('*', { count: 'exact', head: true }),
  ]);
  if (pageResult.error) throw new Error(pageResult.error.message);
  if (allResult.error) throw new Error(allResult.error.message);

  // Who decided each row. A missing profile is a readable state of its own, not a
  // blank name: the reviewer column is set to null when that account is gone.
  const reviewerIds = [
    ...new Set((pageResult.data ?? []).map((row) => row.reviewed_by).filter((id): id is string => Boolean(id))),
  ];
  const reviewers =
    reviewerIds.length > 0
      ? await supabase().from('profiles').select('id, full_name').in('id', reviewerIds)
      : { data: [], error: null };
  const reviewerName = new Map((reviewers.data ?? []).map((row) => [row.id, row.full_name]));

  return {
    rows: (pageResult.data ?? []).map((row) => ({
      id: row.id,
      userId: row.user_id,
      fullName: row.full_name,
      email: row.email,
      phone: row.phone,
      country: row.country,
      dateOfBirth: row.date_of_birth,
      specialities: row.specialities ?? [],
      yearsExperience: row.years_experience,
      certifications: row.certifications,
      bio: row.bio,
      verificationPath: row.verification_path,
      status: row.status,
      submittedAt: row.submitted_at,
      reviewedAt: row.reviewed_at,
      reviewedByName: row.reviewed_by ? reviewerName.get(row.reviewed_by) ?? null : null,
      reviewNote: row.review_note,
      createdAt: row.created_at,
    })),
    total: pageResult.count ?? 0,
    totalAll: allResult.count ?? 0,
  };
}

/**
 * Approve or reject one application.
 *
 * The function itself checks is_admin() and then does what the app's own review
 * flow does: flips the application, promotes the profile to coach and writes the
 * directory row. A client calling it gets a permission error from Postgres.
 */
export async function reviewApplication(params: {
  applicationId: string;
  approve: boolean;
  note: string | null;
}): Promise<string> {
  const { data, error } = await supabase().rpc('approve_coach_application', {
    p_application: params.applicationId,
    p_approve: params.approve,
    p_note: params.note,
  });
  if (error) throw new Error(error.message);
  return data;
}
