import type { CoachApplication } from '../domain/application';
import type { ApplicationStatus } from '../lib/database.types';
import { api } from '../lib/api';

export const APPLICATIONS_PAGE_SIZE = 10;

export interface ApplicationPage {
  rows: CoachApplication[];
  total: number;
  /** Rows across every status, so an empty filtered list can be told from an unreadable table. */
  totalAll: number;
}

interface ApiApplication {
  id: string;
  coach_id: string;
  status: ApplicationStatus;
  created_at: string;
  reviewed_at: string | null;
  review_note: string | null;
  full_name: string | null;
  email: string | null;
  phone: string | null;
  country: string | null;
  date_of_birth: string | null;
  specialities: string[] | null;
  years_experience: number | null;
  certifications: string | null;
  bio: string | null;
  verification_url: string | null;
}

/**
 * The application queue, from the API.
 *
 * The API filters by status and returns the newest decisions with the person's
 * own details, so the screen does not join anything.
 */
export async function listApplications(params: {
  status: ApplicationStatus | null;
  page: number;
}): Promise<ApplicationPage> {
  const status = params.status ?? 'pending';
  const [page_, all] = await Promise.all([
    api.get<{ items: ApiApplication[] }>(`/api/v1/admin/coach-applications?status=${status}`),
    api.get<{ items: ApiApplication[] }>('/api/v1/admin/coach-applications?status=pending'),
  ]);

  const rows = page_.items
    .map((row) => ({
      id: row.id,
      userId: row.coach_id,
      fullName: row.full_name,
      email: row.email,
      phone: row.phone,
      country: row.country,
      dateOfBirth: row.date_of_birth,
      specialities: row.specialities ?? [],
      yearsExperience: row.years_experience,
      certifications: row.certifications,
      bio: row.bio,
      verificationPath: row.verification_url,
      status: row.status,
      submittedAt: row.created_at,
      reviewedAt: row.reviewed_at,
      reviewedByName: null,
      reviewNote: row.review_note,
      createdAt: row.created_at,
    }))
    .sort((a, b) => (a.submittedAt < b.submittedAt ? -1 : 1));

  const from = params.page * APPLICATIONS_PAGE_SIZE;
  return {
    rows: rows.slice(from, from + APPLICATIONS_PAGE_SIZE),
    total: rows.length,
    totalAll: all.items.length,
  };
}

/**
 * Approve or reject one application.
 *
 * The API does the promotion and the mail; the console only asks. A refusal is
 * the API's own message, kept as it came.
 */
export async function reviewApplication(params: {
  applicationId: string;
  approve: boolean;
  note: string | null;
}): Promise<string> {
  const path = `/api/v1/admin/coach-applications/${params.applicationId}/${params.approve ? 'approve' : 'reject'}`;
  const result = params.approve
    ? await api.post<{ status: string; email_sent?: boolean }>(path)
    : await api.post<{ status: string }>(path, { reason: params.note ?? undefined });
  return result.status;
}
