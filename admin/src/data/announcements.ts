import type { Audience, Recipient, RecipientRole, SentAnnouncement } from '../domain/announcement';
import { api } from '../lib/api';
import { t } from '../lib/copy';

/**
 * How many accounts one picker request asks for.
 *
 * The users endpoint refuses more than 100 rows per request. The search runs on
 * the server and the total comes back with the page, so the screen can say it
 * is showing a slice instead of reading the whole club twenty requests deep.
 */
const RECIPIENT_LIMIT = 100;

export const SENT_PAGE_SIZE = 20;

export interface RecipientList {
  rows: Recipient[];
  /** How many accounts match, on the server, so the screen can say "100 of 340". */
  total: number;
}

interface ApiAccount {
  id: string;
  full_name: string | null;
  email: string | null;
  role: RecipientRole | 'admin';
  status: 'active' | 'suspended';
}

/** The counts on the three choices, read from the same endpoint the picker uses. */
export interface AudienceSize {
  coaches: number;
  clients: number;
}

function toRecipient(row: ApiAccount): Recipient {
  return {
    id: row.id,
    name: row.full_name?.trim() || t('حساب من غير اسم'),
    email: row.email,
    role: row.role as RecipientRole,
    suspended: row.status === 'suspended',
  };
}

/**
 * The accounts of one role that match a search, from the API.
 *
 * Admins are excluded by the role filter itself: a message to an admin has no
 * app to land in.
 */
export async function listRecipients(params: { role: RecipientRole; search: string }): Promise<RecipientList> {
  const query = new URLSearchParams({ role: params.role, page: '1', limit: String(RECIPIENT_LIMIT) });
  const term = params.search.trim();
  if (term !== '') query.set('q', term);
  const page = await api.get<{ items: ApiAccount[]; total: number }>(`/api/v1/admin/users?${query.toString()}`);
  return {
    rows: page.items.filter((row) => row.role === params.role).map(toRecipient),
    total: page.total ?? page.items.length,
  };
}

/** How many coaches and clients exist: two one-row reads, not a list of everyone. */
export async function audienceSize(): Promise<AudienceSize> {
  const [coaches, clients] = await Promise.all([
    api.get<{ total: number }>('/api/v1/admin/users?role=coach&limit=1&page=1'),
    api.get<{ total: number }>('/api/v1/admin/users?role=client&limit=1&page=1'),
  ]);
  return { coaches: coaches.total ?? 0, clients: clients.total ?? 0 };
}

/**
 * Write the message: the API writes one notification row per person, which is
 * what both apps read.
 *
 * "Everyone" is the API's own audience rather than a list of ids this console
 * assembled: the server sends it to every active coach and client account, so a
 * broadcast is never quietly cut off at the number of accounts one browser
 * managed to read. Returns how many people now have it.
 */
export async function sendAnnouncement(body: string, audience: Audience): Promise<number> {
  const result =
    audience.kind === 'one'
      ? await api.post<{ status: string; recipients: number }>('/api/v1/admin/announcements', {
          body,
          user_ids: [audience.recipient.id],
        })
      : await api.post<{ status: string; recipients: number }>('/api/v1/admin/announcements', {
          body,
          audience: 'all',
        });
  if (!result.recipients) throw new Error('The API recorded no recipients.');
  return result.recipients;
}

interface ApiSent {
  title: string;
  body: string | null;
  data: { from?: string } | null;
  recipients: number;
  reads: number | null;
  sent_at: string;
}

/**
 * What has been sent from here, one line per send, newest first.
 *
 * The API groups the rows itself, pages them and counts the opens it recorded,
 * so a message to twenty people is one line and "opened by 3" is measured.
 */
export async function listSent(page: number): Promise<{ rows: SentAnnouncement[]; total: number }> {
  const data = await api.get<{ items: ApiSent[]; total: number }>(
    `/api/v1/admin/announcements?page=${page + 1}&limit=${SENT_PAGE_SIZE}`,
  );
  return {
    rows: data.items.map((row, index) => ({
      batchId: `${row.sent_at}-${index}`,
      body: row.body ?? row.title,
      sentAt: row.sent_at,
      recipientCount: row.recipients,
      // The API counts the rows that carry a read time; null means it did not
      // say, and the screen then prints no number at all.
      readCount: row.reads ?? null,
      names: [],
    })),
    total: data.total ?? data.items.length,
  };
}

/** The API's own reason, when a send is refused. */
export function refusedReason(message: string): string | null {
  if (/permission|forbidden|403/i.test(message)) return message;
  return null;
}
