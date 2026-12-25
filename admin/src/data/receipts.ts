import { t } from '../lib/copy';

/** The bucket names the old console used. Kept so the screens can name a file. */
export const COACH_DOCS_BUCKET = 'coach-docs';
export const RECEIPTS_BUCKET = 'receipts';

export type ReceiptLink =
  | { status: 'ok'; url: string; isImage: boolean; objectPath: string }
  /** The row has no file on it at all. */
  | { status: 'none' }
  /** The row names a file and the API has nothing under it. */
  | { status: 'missing' }
  | { status: 'failed'; message: string };

const IMAGE = /\.(png|jpe?g|webp|gif|avif|heic)$/i;

/**
 * A link to a receipt.
 *
 * On the API a receipt is a URL that was stored when the file was uploaded
 * through /api/uploads, and that URL is public by unguessable id, so an <img>
 * can load it directly. A row with nothing on it says so instead of returning a
 * broken link.
 */
export async function receiptUrl(
  path: string | null,
  _bucket: string = COACH_DOCS_BUCKET,
  _expiresInSeconds = 600,
): Promise<ReceiptLink> {
  const raw = path?.trim() ?? '';
  if (raw.length === 0) return { status: 'none' };
  if (!/^https?:\/\//i.test(raw)) {
    return { status: 'failed', message: t('هذا الصف يحمل اسم ملف من التخزين القديم، ولا يوجد ملف تحته في الـAPI.') };
  }
  return { status: 'ok', url: raw, isImage: IMAGE.test(raw), objectPath: raw };
}
