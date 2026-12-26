import crypto from 'node:crypto';
import multer from 'multer';
import { z } from 'zod';
import { q, one } from '../db';
import { env } from '../env';
import { ApiError, badRequest, notFound } from '../util';
import type { Response } from 'express';
import { API_VERSION, Ctx, route } from '../http';
import { fileCsp, uploadLinkValid } from '../security';
import { detectMime, sniffMatches } from '../files';
import { clientIp, rateLimit } from '../ratelimit';
import { getObject, putObject, removeObject, storageConfigured } from '../storage';

/// A phone video is not a receipt. The cap the request may carry is the video
/// one, and the handler holds images and documents to the smaller figure after
/// it has the file, so a 12 MB JPEG is still refused.
const MAX_VIDEO_BYTES = 80 * 1024 * 1024;
const MAX_OTHER_BYTES = 8 * 1024 * 1024;

const upload = multer({
  storage: multer.memoryStorage(),
  limits: { fileSize: MAX_VIDEO_BYTES },
});

/**
 * Send one stored file.
 *
 * Public by unguessable id, so an <img> tag loads it without a token. Files
 * uploaded before the API URL carried its version were recorded as
 * /api/uploads/<id>; that path still serves the same bytes, because those URLs
 * are already stored in profiles, receipts and meal rows.
 */
export async function sendUpload(
  rawId: string,
  res: Response,
  range?: string,
  query?: Record<string, unknown>,
): Promise<void> {
  const id = z.string().uuid().safeParse(rawId);
  if (!id.success) throw notFound('No such file');
  // A bare id is not a link any more: the API has to have signed this one for
  // a signed-in caller, and the signature has to still be in date. A URL that
  // leaked out of a log or a screenshot is worth nothing on its own.
  if (!uploadLinkValid(id.data, query?.exp, query?.sig)) {
    throw new ApiError(
      401,
      'unauthorized',
      'This file link is missing a valid signature or has expired. Read the record again to get a fresh link.',
    );
  }
  const row = await one<{ id: string; mime: string; data: Buffer; storage_path: string | null }>(
    `select id, mime, data, storage_path from api.uploads where id = $1`,
    [id.data],
  );
  if (!row) throw notFound('No such file');
  // A row with a path holds a reference; the bytes are in the bucket. Rows from
  // before the move still carry their bytes and are served the same way as
  // always, so nothing that already works changes.
  const bytes = row.storage_path
    ? (await getObject(row.storage_path, range)).bytes
    : row.data;
  res.setHeader('Content-Type', row.mime);
  // A receipt or a form-check clip is private even when the URL is unguessable:
  // `private` keeps the browser's copy and stops a shared cache or proxy from
  // storing someone's bank transfer next to the next person's request.
  res.setHeader('Cache-Control', 'private, max-age=31536000, immutable');
  // A file is served as a file, never as a page: no sniffing into HTML, no
  // script, no frame, and a name that cannot be guessed from the URL.
  res.setHeader('Content-Security-Policy', fileCsp());
  res.setHeader('Content-Disposition', `inline; filename="${row.id}.${extensionFor(row.mime)}"`);
  // A player asks for a byte range before it plays a clip; a server that cannot
  // answer leaves the bigger ones stuck on a black screen.
  res.setHeader('Accept-Ranges', 'bytes');
  const total = bytes.length;
  const asked = range ? parseRange(range, total) : null;
  if (asked) {
    const chunk = bytes.subarray(asked.start, asked.end + 1);
    res.status(206);
    res.setHeader('Content-Range', `bytes ${asked.start}-${asked.end}/${total}`);
    res.setHeader('Content-Length', String(chunk.length));
    res.end(chunk);
    return;
  }
  res.status(200).send(bytes);
}

/// The one range form a media player sends: `bytes=start-end`, either end
/// optional. Anything else is served whole, which every client accepts.
function parseRange(header: string, total: number): { start: number; end: number } | null {
  const match = /^bytes=(\d*)-(\d*)$/.exec(header.trim());
  if (!match) return null;
  const [, rawStart, rawEnd] = match;
  if (!rawStart && !rawEnd) return null;
  let start: number;
  let end: number;
  if (!rawStart) {
    const last = Number(rawEnd);
    if (!Number.isFinite(last) || last <= 0) return null;
    start = Math.max(0, total - last);
    end = total - 1;
  } else {
    start = Number(rawStart);
    end = rawEnd ? Number(rawEnd) : total - 1;
  }
  if (!Number.isFinite(start) || !Number.isFinite(end)) return null;
  if (start < 0 || start >= total || end < start) return null;
  return { start, end: Math.min(end, total - 1) };
}

const ALLOWED = [
  'image/jpeg',
  'image/png',
  'image/webp',
  'image/heic',
  'video/mp4',
  'video/quicktime',
  'audio/mp4',
  'audio/mpeg',
  'application/pdf',
];

route({
  method: 'post',
  path: '/api/uploads',
  tag: 'Uploads',
  summary: 'Upload a file (multipart field "file") and get a URL back',
  description:
    'Files up to 8 MB, and videos up to 80 MB, stored in Postgres so they survive a host restart. A clip is shrunk to 720p on the phone before it is sent, so the cap is a backstop. Use the returned `url` anywhere the API asks for a receipt, meal photo, avatar or form-check clip.',
  auth: 'any',
  responses: { '400': 'Unsupported file type', '413': 'File too large' },
  handler: async ({ req, res, user }: Ctx) => {
    await new Promise<void>((resolve, reject) => {
      upload.single('file')(req as any, res as any, (err: any) => (err ? reject(err) : resolve()));
    });
    const file = (req as any).file as
      | { mimetype: string; size: number; buffer: Buffer; originalname?: string }
      | undefined;
    if (!file) throw badRequest('Send the file in a multipart field named "file"');
    // A client that sends application/octet-stream (or nothing) is not sending
    // a type we cannot accept: it is not sending a type at all. The bytes are
    // read instead, and the name is the last word.
    if (!ALLOWED.includes(file.mimetype)) {
      const detected = detectMime(file.buffer, file.originalname);
      if (detected == null) {
        throw badRequest(`Unsupported file type ${file.mimetype}. Allowed: ${ALLOWED.join(', ')}`);
      }
      file.mimetype = detected;
    }
    const isVideo = file.mimetype === 'video/mp4' || file.mimetype === 'video/quicktime';
    const cap = isVideo ? MAX_VIDEO_BYTES : MAX_OTHER_BYTES;
    if (file.size > cap) {
      throw new ApiError(
        413,
        'file_too_large',
        `That file is ${(file.size / 1024 / 1024).toFixed(1)} MB. The limit is ${cap / 1024 / 1024} MB for ${isVideo ? 'a video' : 'this file'}.`,
      );
    }
    // The declared type is the caller's word; the bytes have to agree with it.
    if (!sniffMatches(file.mimetype, file.buffer)) {
      throw badRequest(`That file does not look like ${file.mimetype}. Upload the real file.`);
    }
    // Uploads are storage: cap how fast one account can fill it.
    await rateLimit(`upload:${user!.id}`, 60, 10 * 60_000);
    await rateLimit(`upload-ip:${clientIp(req)}`, 120, 10 * 60_000);
    // The file goes to the bucket and the row keeps its path. With no bucket
    // configured the bytes stay in the row, which is what a local run does.
    const storagePath = storageConfigured()
      ? `${user!.id}/${crypto.randomUUID()}`
      : null;
    if (storagePath) await putObject(storagePath, file.buffer, file.mimetype);
    const row = await one<{ id: string }>(
      `insert into api.uploads (owner_id, mime, byte_size, data, storage_path) values ($1,$2,$3,$4,$5) returning id`,
      [user!.id, file.mimetype, file.size, storagePath ? Buffer.alloc(0) : file.buffer, storagePath],
    );
    return {
      id: row!.id,
      url: `${env.publicBaseUrl}/api/${API_VERSION}/uploads/${row!.id}`,
      mime: file.mimetype,
      byte_size: file.size,
    };
  },
});

route({
  method: 'get',
  path: '/api/uploads/:id',
  tag: 'Uploads',
  summary: 'Read an uploaded file',
  description:
    'The URL the API hands out carries a short-lived signature, so an <img> tag loads it without a token header and a bare id is refused.',
  auth: 'public',
  handler: async ({ params, res, req }: Ctx) => sendUpload(params.id, res, req.headers.range, req.query),
});

route({
  method: 'delete',
  path: '/api/uploads/:id',
  tag: 'Uploads',
  summary: 'Delete one of my uploads',
  auth: 'any',
  handler: async ({ params, user }: Ctx) => {
    const id = z.string().uuid().safeParse(params.id);
    if (!id.success) throw notFound('No such upload for this account');
    const rows = await q<{ id: string; storage_path: string | null }>(
      `delete from api.uploads where id = $1 and owner_id = $2 returning id, storage_path`,
      [id.data, user!.id],
    );
    if (!rows.length) throw new ApiError(404, 'not_found', 'No such upload for this account');
    // The row is the record and it is already gone; a bucket that refuses costs
    // the delete nothing but leaves an orphan, which is logged, not thrown.
    if (rows[0].storage_path) {
      await removeObject(rows[0].storage_path).catch((error: any) =>
        console.error('[uploads] object delete failed', error?.message || error),
      );
    }
    return { status: 'deleted', id: rows[0].id };
  },
});

/** The extension the browser should see beside the type it is given. */
function extensionFor(mime: string): string {
  switch (mime) {
    case 'image/jpeg':
      return 'jpg';
    case 'image/png':
      return 'png';
    case 'image/webp':
      return 'webp';
    case 'image/heic':
      return 'heic';
    case 'video/mp4':
      return 'mp4';
    case 'video/quicktime':
      return 'mov';
    case 'application/pdf':
      return 'pdf';
    default:
      return 'bin';
  }
}
