import type { AccountStatus, Role } from '../lib/database.types';
import { t } from '../lib/copy';

export interface Account {
  id: string;
  fullName: string | null;
  avatarUrl: string | null;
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

/** Read through a getter, so a label follows the language at render time. */
export const ROLE_LABELS: Record<Role, string> = {
  get client() {
    return t('عميل');
  },
  get coach() {
    return t('مدرب');
  },
  get admin() {
    return t('أدمن');
  },
};

export const STATUS_LABELS: Record<AccountStatus, string> = {
  get active() {
    return t('نشط');
  },
  get suspended() {
    return t('موقوف');
  },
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
