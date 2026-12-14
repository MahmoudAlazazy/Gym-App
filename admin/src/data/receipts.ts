import { supabase } from '../lib/supabase';

/** The bucket coach applications write their verification document into. */
export const COACH_DOCS_BUCKET = 'coach-docs';

/** The bucket a client writes the picture of his transfer into. */
export const RECEIPTS_BUCKET = 'receipts';

export type ReceiptLink =
  | { status: 'ok'; url: string; isImage: boolean; objectPath: string }
  /** The row has no file name on it at all. */
  | { status: 'none' }
  /** The row names a file, and storage has nothing under that name. */
  | { status: 'missing' }
  | { status: 'failed'; message: string };

const IMAGE = /\.(png|jpe?g|webp|gif|avif|heic)$/i;

/**
 * A short-lived link to a receipt in a private bucket.
 *
 * Both queues keep the object name only ("<user id>/<timestamp>.jpg"), so it
 * goes to storage as is. Both buckets are private and their own policies cover
 * the uploader, which is why an admin read policy has to exist before this can
 * return anything.
 */
export async function receiptUrl(
  path: string | null,
  bucket: string = COACH_DOCS_BUCKET,
  expiresInSeconds = 600,
): Promise<ReceiptLink> {
  const raw = path?.trim() ?? '';
  if (raw.length === 0) return { status: 'none' };

  // Tolerate a stored value that already carries the bucket name.
  const objectPath = raw.startsWith(`${bucket}/`) ? raw.slice(bucket.length + 1) : raw;

  const { data, error } = await supabase().storage.from(bucket).createSignedUrl(objectPath, expiresInSeconds);

  if (error || !data?.signedUrl) {
    const message = error?.message ?? 'No signed link came back.';
    // Storage answers a request for an object that is not there with a
    // not-found. That is not a fault to retry: there is no file to show, and
    // retrying can never produce one.
    if (/not found|does not exist|no such object|"statusCode"\s*:\s*"?404|\b404\b/i.test(message)) {
      return { status: 'missing' };
    }
    return { status: 'failed', message: `Could not load the receipt: ${message}.` };
  }

  return { status: 'ok', url: data.signedUrl, isImage: IMAGE.test(objectPath), objectPath };
}
