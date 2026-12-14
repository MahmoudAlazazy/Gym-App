import type { AccountStatus, Role } from '../lib/database.types';

export interface Account {
  id: string;
  fullName: string | null;
  email: string | null;
  phone: string | null;
  role: Role;
  status: AccountStatus;
  createdAt: string;
  coachListed: boolean | null;
  activeSubscriptions: number;
}

export interface AccountPage {
  rows: Account[];
  total: number;
}

export const ROLE_LABELS: Record<Role, string> = {
  client: 'Client',
  coach: 'Coach',
  admin: 'Admin',
};

export const STATUS_LABELS: Record<AccountStatus, string> = {
  active: 'Active',
  suspended: 'Suspended',
};

export const ROLE_TONE: Record<Role, 'neutral' | 'gold' | 'red'> = {
  client: 'neutral',
  coach: 'gold',
  admin: 'red',
};

export const STATUS_TONE: Record<AccountStatus, 'green' | 'red'> = {
  active: 'green',
  suspended: 'red',
};
