import type { Recipient, RecipientRole, SentAnnouncement } from '../domain/announcement';
import { api } from '../lib/api';

// The users endpoint refuses more than 100 rows per request, so the list is
// read a page at a time until every account is in: asking for 500 in one go
// came back 400 and left the screen with nobody to send to.
const RECIPIENT_PAGE = 100;
const RECIPIENT_MAX_PAGES = 20;
export const SENT_PAGE_SIZE = 20;
/** Kept for the screen's own wording about how much of the history it read. */
export const SENT_SCAN_LIMIT = 50;

export type RecipientList = {
  coaches: Recipient[];
  clients: Recipient[];
  /** How many accounts exist in total, so the screen can say when it is showing a slice. */
  total: number;
};

interface ApiAccount {
  id: string;
  full_name: string | null;
  email: string | null;
  role: RecipientRole | 'admin';
  status: 'active' | 'suspended';
}

/**
 * Every account that can receive a message, split by role, from the API.
 *
 * Admins are dropped here: a message to an admin has no app to land in.
 */
export async function listRecipients(search: string): Promise<RecipientList> {
  const rows: ApiAccount[] = [];
  let total = 0;
  for (let index = 0; index < RECIPIENT_MAX_PAGES; index += 1) {
    const query = new URLSearchParams({ limit: String(RECIPIENT_PAGE), page: String(index + 1) });
    if (search.trim() !== '') query.set('q', search.trim());
    const page = await api.get<{ items: ApiAccount[]; total: number }>(`/api/v1/admin/users?${query.toString()}`);
    rows.push(...page.items);
    total = page.total;
    if (rows.length >= total || page.items.length === 0) break;
  }

  const recipients = rows
    .filter((row) => row.role === 'coach' || row.role === 'client')
    .map<Recipient>((row) => ({
      id: row.id,
      name: row.full_name?.trim() || 'No name on the account',
      email: row.email,
      role: row.role as RecipientRole,
      suspended: row.status === 'suspended',
    }));

  return {
    coaches: recipients.filter((row) => row.role === 'coach'),
    clients: recipients.filter((row) => row.role === 'client'),
    total,
  };
}

/**
 * Write the message: the API writes one notification row per person, which is
 * what both apps read.
 *
 * Returns how many people now have it.
 */
export async function sendAnnouncement(body: string, userIds: string[]): Promise<number> {
  if (userIds.length === 0) throw new Error('There is nobody to send this to.');
  const result = await api.post<{ status: string; recipients: number }>('/api/v1/admin/announcements', {
    body,
    user_ids: userIds,
  });
  return result.recipients;
}

interface ApiSent {
  title: string;
  body: string | null;
  data: { from?: string } | null;
  recipients: number;
  sent_at: string;
}

/**
 * What has been sent from here, one line per send, newest first.
 *
 * The API groups the rows itself, so a message to twenty people is one line.
 */
export async function listSent(page: number): Promise<{ rows: SentAnnouncement[]; total: number; scanned: number }> {
  const data = await api.get<{ items: ApiSent[] }>('/api/v1/admin/announcements');
  const grouped: SentAnnouncement[] = data.items.map((row, index) => ({
    batchId: `${row.sent_at}-${index}`,
    body: row.body ?? row.title,
    sentAt: row.sent_at,
    recipientCount: row.recipients,
    // The API does not report reads per send, and the console does not invent one.
    readCount: 0,
    names: [],
  }));

  const from = page * SENT_PAGE_SIZE;
  return {
    rows: grouped.slice(from, from + SENT_PAGE_SIZE),
    total: grouped.length,
    scanned: grouped.length,
  };
}

/** The API's own reason, when a send is refused. */
export function refusedReason(message: string): string | null {
  if (/permission|forbidden|403/i.test(message)) return message;
  return null;
}
