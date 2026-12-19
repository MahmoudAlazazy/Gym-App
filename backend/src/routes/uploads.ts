import multer from 'multer';
import { z } from 'zod';
import { q, one } from '../db';
import { env } from '../env';
import { ApiError, badRequest, notFound } from '../util';
import type { Response } from 'express';
import { API_VERSION, Ctx, route } from '../http';
import { fileCsp } from '../security';
import { detectMime, sniffMatches } from '../files';
import { clientIp, rateLimit } from '../ratelimit';

/// A phone video is not a receipt. The cap the request may carry is the video
/// one, and the handler holds images and documents to the smaller figure after
/// it has the file, so a 12 MB JPEG is still refused.
const MAX_VIDEO_BYTES = 25 * 1024 * 1024;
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
export async function sendUpload(rawId: string, res: Response): Promise<void> {
  const id = z.string().uuid().safeParse(rawId);
  if (!id.success) throw notFound('No such file');
  const row = await one<{ id: string; mime: string; data: Buffer }>(
    `select id, mime, data from api.uploads where id = $1`,
    [id.data],
  );
  if (!row) throw notFound('No such file');
  res.setHeader('Content-Type', row.mime);
  res.setHeader('Cache-Control', 'public, max-age=31536000, immutable');
  // A file is served as a file, never as a page: no sniffing into HTML, no
  // script, no frame, and a name that cannot be guessed from the URL.
  res.setHeader('Content-Security-Policy', fileCsp());
  res.setHeader('Content-Disposition', `inline; filename="${row.id}.${extensionFor(row.mime)}"`);
  res.status(200).send(row.data);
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
    'Files up to 8 MB, and videos up to 25 MB, stored in Postgres so they survive a host restart. Use the returned `url` anywhere the API asks for a receipt, meal photo, avatar or form-check clip.',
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
    rateLimit(`upload:${user!.id}`, 60, 10 * 60_000);
    rateLimit(`upload-ip:${clientIp(req)}`, 120, 10 * 60_000);
    const row = await one<{ id: string }>(
      `insert into api.uploads (owner_id, mime, byte_size, data) values ($1,$2,$3,$4) returning id`,
      [user!.id, file.mimetype, file.size, file.buffer],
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
  description: 'Public by unguessable id so an <img> tag can load it without a token.',
  auth: 'public',
  handler: async ({ params, res }: Ctx) => sendUpload(params.id, res),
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
    const rows = await q<{ id: string }>(`delete from api.uploads where id = $1 and owner_id = $2 returning id`, [id.data, user!.id]);
    if (!rows.length) throw new ApiError(404, 'not_found', 'No such upload for this account');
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
