import { supabase } from '../lib/supabase';
import type { Recipient, RecipientRole, SentAnnouncement } from '../domain/announcement';

const RECIPIENT_LIMIT = 500;
export const SENT_PAGE_SIZE = 20;
/** How many message rows the sent list reads before grouping them into sends. */
export const SENT_SCAN_LIMIT = 500;

type AccountRow = {
  id: string;
  full_name: string | null;
  email: string | null;
  role: RecipientRole | 'admin';
  status: 'active' | 'suspended';
  total_count: number;
};

export type RecipientList = {
  coaches: Recipient[];
  clients: Recipient[];
  /** How many accounts exist in total, so the screen can say when it is showing a slice. */
  total: number;
};

/**
 * Every account that can receive a message, split by role.
 *
 * Names come from `admin_accounts()` (23-admin-people.sql) because that is the
 * one read that also carries the email, which is what tells two people with the
 * same name apart. Admins are dropped here: a message to an admin has no app to
 * land in, and the database refuses it too.
 */
export async function listRecipients(search: string): Promise<RecipientList> {
  const { data, error } = await supabase().rpc('admin_accounts', {
    p_search: search.trim() === '' ? null : search.trim(),
    p_role: null,
    p_status: null,
    p_limit: RECIPIENT_LIMIT,
    p_offset: 0,
  });
  if (error) throw new Error(error.message);

  const rows = (data ?? []) as AccountRow[];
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
    total: rows.length > 0 ? Number(rows[0].total_count) : 0,
  };
}

/**
 * Write the message: one row per person, straight into the table the app reads.
 *
 * This is the admin's own authenticated session doing the insert, so the row is
 * checked by the database's policy rather than by a function: is_admin(), kind
 * 'announcement', no title. The app needs no change to receive it.
 *
 * `batchId` ties one send together, so a message to everyone is one line in the
 * sent list instead of one line per person.
 *
 * Returns how many people now have it.
 */
export async function sendAnnouncement(body: string, userIds: string[]): Promise<number> {
  if (userIds.length === 0) throw new Error('There is nobody to send this to.');

  const batchId = crypto.randomUUID();
  const rows = userIds.map((userId) => ({
    user_id: userId,
    kind: 'announcement' as const,
    title: null,
    body,
    batch_id: batchId,
  }));

  const { error } = await supabase().from('notifications').insert(rows);
  if (error) throw new Error(error.message);
  return rows.length;
}

type MessageRow = {
  id: string;
  user_id: string;
  body: string | null;
  batch_id: string | null;
  read_at: string | null;
  created_at: string;
};

type PersonRow = { id: string; full_name: string | null };

/**
 * What has been sent from here, one line per send, newest first.
 *
 * Read straight from the table: the admin's session can see announcement rows
 * (the policy in 24-notifications.sql says so) and nothing else of anyone
 * else's. Rows that share a batch id are one send, so they are grouped here.
 */
export async function listSent(page: number): Promise<{ rows: SentAnnouncement[]; total: number; scanned: number }> {
  const client = supabase();
  const [messages, people] = await Promise.all([
    client
      .from('notifications')
      .select('id, user_id, body, batch_id, read_at, created_at')
      .eq('kind', 'announcement')
      .order('created_at', { ascending: false })
      .limit(SENT_SCAN_LIMIT),
    client.from('profiles').select('id, full_name'),
  ]);

  if (messages.error) throw new Error(messages.error.message);
  if (people.error) throw new Error(people.error.message);

  const names = new Map<string, string>();
  for (const person of (people.data ?? []) as PersonRow[]) {
    names.set(person.id, person.full_name?.trim() || 'No name on the account');
  }

  const batches = new Map<string, { sentAt: string; body: string; names: string[]; read: number }>();
  for (const row of (messages.data ?? []) as MessageRow[]) {
    // A row with no batch id is still one send of one person.
    const key = row.batch_id ?? row.id;
    const current = batches.get(key);
    const name = names.get(row.user_id) ?? 'An account that is no longer readable';
    if (!current) {
      batches.set(key, {
        sentAt: row.created_at,
        body: row.body ?? '',
        names: [name],
        read: row.read_at ? 1 : 0,
      });
      continue;
    }
    current.names.push(name);
    if (row.read_at) current.read += 1;
    if (row.created_at < current.sentAt) current.sentAt = row.created_at;
  }

  const grouped: SentAnnouncement[] = [...batches.entries()]
    .map(([batchId, value]) => ({
      batchId,
      body: value.body,
      sentAt: value.sentAt,
      recipientCount: value.names.length,
      readCount: value.read,
      names: value.names.sort((a, b) => a.localeCompare(b)),
    }))
    .sort((a, b) => (a.sentAt < b.sentAt ? 1 : a.sentAt > b.sentAt ? -1 : 0));

  const from = page * SENT_PAGE_SIZE;
  return {
    rows: grouped.slice(from, from + SENT_PAGE_SIZE),
    total: grouped.length,
    scanned: (messages.data ?? []).length,
  };
}

/**
 * The database's own reason, when a send is refused.
 *
 * A refusal here is a fact about the project, not a broken screen: the policy
 * that lets an admin write an announcement, or the kind check that allows it, is
 * missing. Say which file closes the gap and leave the real message visible.
 */
export function refusedReason(message: string): string | null {
  // The table as it stands on a project that has not run the file yet: the kind
  // check refuses an announcement, title is still not null, batch_id is missing.
  if (/check constraint|23514|not-null|23502|batch_id|PGRST204|42703/i.test(message)) {
    return 'The database does not take this kind of message yet. supabase/24-notifications.sql brings the table in line.';
  }
  if (/row-level security|policy|permission denied|42501|PGRST205/i.test(message)) {
    return 'The database refused the insert. supabase/24-notifications.sql adds the admin policy that allows it.';
  }
  return null;
}
