import { t, tt } from '../lib/copy';

/** Who a message can go to. A message is never sent to an admin: an admin has no app to receive it. */
export type RecipientRole = 'coach' | 'client';

export type Recipient = {
  id: string;
  name: string;
  email: string | null;
  role: RecipientRole;
  suspended: boolean;
};

/** One person, or everyone the app can reach. */
export type Audience = { kind: 'one'; recipient: Recipient } | { kind: 'everyone' };

/** One send, however many people got it. */
export type SentAnnouncement = {
  batchId: string;
  body: string;
  sentAt: string;
  recipientCount: number;
  readCount: number;
  names: string[];
};

/** The longest message the database takes. The screen says the same number. */
export const MESSAGE_LIMIT = 4000;

export function displayName(recipient: Recipient): string {
  return recipient.name;
}

/** The line under a sent row: who, in the words the console uses everywhere. */
export function audienceLabel(sent: SentAnnouncement): string {
  if (sent.recipientCount === 1) return sent.names[0] ?? t('شخص واحد');
  return tt`الجميع · ${sent.recipientCount} أشخاص`;
}

/** "read by 3 of 12", or the plain truth when nobody has opened it yet. */
export function readLabel(sent: SentAnnouncement): string {
  if (sent.recipientCount === 1) return sent.readCount > 0 ? t('قُرئت') : t('لم تُفتح بعد');
  return tt`فتحها ${sent.readCount} من ${sent.recipientCount}`;
}
