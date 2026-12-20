"use strict";
var __importDefault = (this && this.__importDefault) || function (mod) {
    return (mod && mod.__esModule) ? mod : { "default": mod };
};
Object.defineProperty(exports, "__esModule", { value: true });
exports.sendUpload = sendUpload;
const multer_1 = __importDefault(require("multer"));
const zod_1 = require("zod");
const db_1 = require("../db");
const env_1 = require("../env");
const util_1 = require("../util");
const http_1 = require("../http");
const security_1 = require("../security");
const files_1 = require("../files");
const ratelimit_1 = require("../ratelimit");
/// A phone video is not a receipt. The cap the request may carry is the video
/// one, and the handler holds images and documents to the smaller figure after
/// it has the file, so a 12 MB JPEG is still refused.
const MAX_VIDEO_BYTES = 25 * 1024 * 1024;
const MAX_OTHER_BYTES = 8 * 1024 * 1024;
const upload = (0, multer_1.default)({
    storage: multer_1.default.memoryStorage(),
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
async function sendUpload(rawId, res, range) {
    const id = zod_1.z.string().uuid().safeParse(rawId);
    if (!id.success)
        throw (0, util_1.notFound)('No such file');
    const row = await (0, db_1.one)(`select id, mime, data from api.uploads where id = $1`, [id.data]);
    if (!row)
        throw (0, util_1.notFound)('No such file');
    res.setHeader('Content-Type', row.mime);
    res.setHeader('Cache-Control', 'public, max-age=31536000, immutable');
    // A file is served as a file, never as a page: no sniffing into HTML, no
    // script, no frame, and a name that cannot be guessed from the URL.
    res.setHeader('Content-Security-Policy', (0, security_1.fileCsp)());
    res.setHeader('Content-Disposition', `inline; filename="${row.id}.${extensionFor(row.mime)}"`);
    // A player asks for a byte range before it plays a clip; a server that cannot
    // answer leaves the bigger ones stuck on a black screen.
    res.setHeader('Accept-Ranges', 'bytes');
    const total = row.data.length;
    const asked = range ? parseRange(range, total) : null;
    if (asked) {
        const chunk = row.data.subarray(asked.start, asked.end + 1);
        res.status(206);
        res.setHeader('Content-Range', `bytes ${asked.start}-${asked.end}/${total}`);
        res.setHeader('Content-Length', String(chunk.length));
        res.end(chunk);
        return;
    }
    res.status(200).send(row.data);
}
/// The one range form a media player sends: `bytes=start-end`, either end
/// optional. Anything else is served whole, which every client accepts.
function parseRange(header, total) {
    const match = /^bytes=(\d*)-(\d*)$/.exec(header.trim());
    if (!match)
        return null;
    const [, rawStart, rawEnd] = match;
    if (!rawStart && !rawEnd)
        return null;
    let start;
    let end;
    if (!rawStart) {
        const last = Number(rawEnd);
        if (!Number.isFinite(last) || last <= 0)
            return null;
        start = Math.max(0, total - last);
        end = total - 1;
    }
    else {
        start = Number(rawStart);
        end = rawEnd ? Number(rawEnd) : total - 1;
    }
    if (!Number.isFinite(start) || !Number.isFinite(end))
        return null;
    if (start < 0 || start >= total || end < start)
        return null;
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
(0, http_1.route)({
    method: 'post',
    path: '/api/uploads',
    tag: 'Uploads',
    summary: 'Upload a file (multipart field "file") and get a URL back',
    description: 'Files up to 8 MB, and videos up to 25 MB, stored in Postgres so they survive a host restart. Use the returned `url` anywhere the API asks for a receipt, meal photo, avatar or form-check clip.',
    auth: 'any',
    responses: { '400': 'Unsupported file type', '413': 'File too large' },
    handler: async ({ req, res, user }) => {
        await new Promise((resolve, reject) => {
            upload.single('file')(req, res, (err) => (err ? reject(err) : resolve()));
        });
        const file = req.file;
        if (!file)
            throw (0, util_1.badRequest)('Send the file in a multipart field named "file"');
        // A client that sends application/octet-stream (or nothing) is not sending
        // a type we cannot accept: it is not sending a type at all. The bytes are
        // read instead, and the name is the last word.
        if (!ALLOWED.includes(file.mimetype)) {
            const detected = (0, files_1.detectMime)(file.buffer, file.originalname);
            if (detected == null) {
                throw (0, util_1.badRequest)(`Unsupported file type ${file.mimetype}. Allowed: ${ALLOWED.join(', ')}`);
            }
            file.mimetype = detected;
        }
        const isVideo = file.mimetype === 'video/mp4' || file.mimetype === 'video/quicktime';
        const cap = isVideo ? MAX_VIDEO_BYTES : MAX_OTHER_BYTES;
        if (file.size > cap) {
            throw new util_1.ApiError(413, 'file_too_large', `That file is ${(file.size / 1024 / 1024).toFixed(1)} MB. The limit is ${cap / 1024 / 1024} MB for ${isVideo ? 'a video' : 'this file'}.`);
        }
        // The declared type is the caller's word; the bytes have to agree with it.
        if (!(0, files_1.sniffMatches)(file.mimetype, file.buffer)) {
            throw (0, util_1.badRequest)(`That file does not look like ${file.mimetype}. Upload the real file.`);
        }
        // Uploads are storage: cap how fast one account can fill it.
        (0, ratelimit_1.rateLimit)(`upload:${user.id}`, 60, 10 * 60_000);
        (0, ratelimit_1.rateLimit)(`upload-ip:${(0, ratelimit_1.clientIp)(req)}`, 120, 10 * 60_000);
        const row = await (0, db_1.one)(`insert into api.uploads (owner_id, mime, byte_size, data) values ($1,$2,$3,$4) returning id`, [user.id, file.mimetype, file.size, file.buffer]);
        return {
            id: row.id,
            url: `${env_1.env.publicBaseUrl}/api/${http_1.API_VERSION}/uploads/${row.id}`,
            mime: file.mimetype,
            byte_size: file.size,
        };
    },
});
(0, http_1.route)({
    method: 'get',
    path: '/api/uploads/:id',
    tag: 'Uploads',
    summary: 'Read an uploaded file',
    description: 'Public by unguessable id so an <img> tag can load it without a token.',
    auth: 'public',
    handler: async ({ params, res, req }) => sendUpload(params.id, res, req.headers.range),
});
(0, http_1.route)({
    method: 'delete',
    path: '/api/uploads/:id',
    tag: 'Uploads',
    summary: 'Delete one of my uploads',
    auth: 'any',
    handler: async ({ params, user }) => {
        const id = zod_1.z.string().uuid().safeParse(params.id);
        if (!id.success)
            throw (0, util_1.notFound)('No such upload for this account');
        const rows = await (0, db_1.q)(`delete from api.uploads where id = $1 and owner_id = $2 returning id`, [id.data, user.id]);
        if (!rows.length)
            throw new util_1.ApiError(404, 'not_found', 'No such upload for this account');
        return { status: 'deleted', id: rows[0].id };
    },
});
/** The extension the browser should see beside the type it is given. */
function extensionFor(mime) {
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
