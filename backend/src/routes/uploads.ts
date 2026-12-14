import multer from 'multer';
import { z } from 'zod';
import { q, one } from '../db';
import { env } from '../env';
import { ApiError, badRequest, notFound } from '../util';
import { Ctx, route } from '../http';

const upload = multer({
  storage: multer.memoryStorage(),
  limits: { fileSize: 8 * 1024 * 1024 },
});

const ALLOWED = ['image/jpeg', 'image/png', 'image/webp', 'image/heic', 'video/mp4', 'video/quicktime', 'application/pdf'];

route({
  method: 'post',
  path: '/api/uploads',
  tag: 'Uploads',
  summary: 'Upload a file (multipart field "file") and get a URL back',
  description:
    'Files up to 8 MB, stored in Postgres so they survive a host restart. Use the returned `url` anywhere the API asks for a receipt, meal photo, avatar or form-check clip.',
  auth: 'any',
  responses: { '400': 'Unsupported file type', '413': 'File too large' },
  handler: async ({ req, res, user }: Ctx) => {
    await new Promise<void>((resolve, reject) => {
      upload.single('file')(req as any, res as any, (err: any) => (err ? reject(err) : resolve()));
    });
    const file = (req as any).file as { mimetype: string; size: number; buffer: Buffer } | undefined;
    if (!file) throw badRequest('Send the file in a multipart field named "file"');
    if (!ALLOWED.includes(file.mimetype)) {
      throw badRequest(`Unsupported file type ${file.mimetype}. Allowed: ${ALLOWED.join(', ')}`);
    }
    const row = await one<{ id: string }>(
      `insert into api.uploads (owner_id, mime, byte_size, data) values ($1,$2,$3,$4) returning id`,
      [user!.id, file.mimetype, file.size, file.buffer],
    );
    return {
      id: row!.id,
      url: `${env.publicBaseUrl}/api/uploads/${row!.id}`,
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
  handler: async ({ params, res }: Ctx) => {
    const id = z.string().uuid().safeParse(params.id);
    if (!id.success) throw notFound('No such file');
    const row = await one<{ mime: string; data: Buffer }>(`select mime, data from api.uploads where id = $1`, [id.data]);
    if (!row) throw notFound('No such file');
    res.setHeader('Content-Type', row.mime);
    res.setHeader('Cache-Control', 'public, max-age=31536000, immutable');
    res.status(200).send(row.data);
  },
});

route({
  method: 'delete',
  path: '/api/uploads/:id',
  tag: 'Uploads',
  summary: 'Delete one of my uploads',
  auth: 'any',
  handler: async ({ params, user }: Ctx) => {
    const rows = await q<{ id: string }>(`delete from api.uploads where id = $1 and owner_id = $2 returning id`, [params.id, user!.id]);
    if (!rows.length) throw new ApiError(404, 'not_found', 'No such upload for this account');
    return { status: 'deleted', id: rows[0].id };
  },
});
