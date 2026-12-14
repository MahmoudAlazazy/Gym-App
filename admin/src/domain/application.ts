import type { ApplicationStatus } from '../lib/database.types';

export interface CoachApplication {
  id: string;
  userId: string;
  fullName: string | null;
  email: string | null;
  phone: string | null;
  country: string | null;
  dateOfBirth: string | null;
  specialities: string[];
  yearsExperience: number | null;
  certifications: string | null;
  bio: string | null;
  verificationPath: string | null;
  status: ApplicationStatus;
  submittedAt: string | null;
  reviewedAt: string | null;
  reviewedByName: string | null;
  reviewNote: string | null;
  createdAt: string;
}

export const APPLICATION_STATUS_LABELS: Record<ApplicationStatus, string> = {
  draft: 'مسودة',
  pending: 'تحت المراجعة',
  approved: 'مقبول',
  rejected: 'مرفوض',
};
