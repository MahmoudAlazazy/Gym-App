"use strict";
var __createBinding = (this && this.__createBinding) || (Object.create ? (function(o, m, k, k2) {
    if (k2 === undefined) k2 = k;
    var desc = Object.getOwnPropertyDescriptor(m, k);
    if (!desc || ("get" in desc ? !m.__esModule : desc.writable || desc.configurable)) {
      desc = { enumerable: true, get: function() { return m[k]; } };
    }
    Object.defineProperty(o, k2, desc);
}) : (function(o, m, k, k2) {
    if (k2 === undefined) k2 = k;
    o[k2] = m[k];
}));
var __setModuleDefault = (this && this.__setModuleDefault) || (Object.create ? (function(o, v) {
    Object.defineProperty(o, "default", { enumerable: true, value: v });
}) : function(o, v) {
    o["default"] = v;
});
var __importStar = (this && this.__importStar) || function (mod) {
    if (mod && mod.__esModule) return mod;
    var result = {};
    if (mod != null) for (var k in mod) if (k !== "default" && Object.prototype.hasOwnProperty.call(mod, k)) __createBinding(result, mod, k);
    __setModuleDefault(result, mod);
    return result;
};
var __importDefault = (this && this.__importDefault) || function (mod) {
    return (mod && mod.__esModule) ? mod : { "default": mod };
};
Object.defineProperty(exports, "__esModule", { value: true });
exports.conflict = exports.notFound = exports.forbidden = exports.unauthorized = exports.badRequest = exports.ApiError = void 0;
exports.sha256 = sha256;
exports.randomCode = randomCode;
exports.randomToken = randomToken;
exports.addMinutes = addMinutes;
exports.addDays = addDays;
exports.pagination = pagination;
exports.list = list;
exports.today = today;
exports.maskEmail = maskEmail;
exports.idempotent = idempotent;
exports.audit = audit;
exports.requestKey = requestKey;
const crypto_1 = __importDefault(require("crypto"));
class ApiError extends Error {
    status;
    code;
    details;
    constructor(status, code, message, details) {
        super(message);
        this.status = status;
        this.code = code;
        this.details = details;
    }
}
exports.ApiError = ApiError;
const badRequest = (message, details) => new ApiError(400, 'bad_request', message, details);
exports.badRequest = badRequest;
const unauthorized = (message = 'Missing or invalid access token') => new ApiError(401, 'unauthorized', message);
exports.unauthorized = unauthorized;
const forbidden = (message, code = 'forbidden') => new ApiError(403, code, message);
exports.forbidden = forbidden;
const notFound = (message = 'Not found') => new ApiError(404, 'not_found', message);
exports.notFound = notFound;
const conflict = (message, code = 'conflict') => new ApiError(409, code, message);
exports.conflict = conflict;
function sha256(value) {
    return crypto_1.default.createHash('sha256').update(value).digest('hex');
}
function randomCode(digits = 6) {
    const max = 10 ** digits;
    return String(crypto_1.default.randomInt(0, max)).padStart(digits, '0');
}
function randomToken(bytes = 32) {
    return crypto_1.default.randomBytes(bytes).toString('hex');
}
function addMinutes(minutes) {
    return new Date(Date.now() + minutes * 60_000);
}
function addDays(days) {
    return new Date(Date.now() + days * 86_400_000);
}
function pagination(query) {
    const page = Math.max(1, Number(query.page ?? 1) || 1);
    const limit = Math.min(100, Math.max(1, Number(query.limit ?? 20) || 20));
    return { page, limit, offset: (page - 1) * limit };
}
function list(items, total, page, limit) {
    return { items, page, limit, total, has_more: page * limit < total };
}
/** Local YYYY-MM-DD, used for date columns. */
function today() {
    return new Date().toISOString().slice(0, 10);
}
function maskEmail(email) {
    const [name, domain] = email.split('@');
    if (!domain)
        return email;
    const head = name.slice(0, 2);
    return `${head}${'*'.repeat(Math.max(1, name.length - 2))}@${domain}`;
}
/* ---------------- idempotency ---------------- */
async function idempotent(opts) {
    const { key, route, userId, run } = opts;
    if (!key)
        return run();
    const { one, q } = await Promise.resolve().then(() => __importStar(require('./db')));
    // Scoped to the caller: an idempotency key is a client-chosen string, and the
    // stored response can contain a token pair. Looking it up by key and route
    // alone would let anyone who guesses a key replay another account's answer.
    const existing = await one(`select response from api.idempotency
      where key = $1 and route = $2 and user_id is not distinct from $3
        and created_at > now() - interval '24 hours'`, [key, route, userId]);
    if (existing)
        return existing.response;
    const result = await run();
    await q(`insert into api.idempotency (key, route, user_id, response) values ($1,$2,$3,$4) on conflict (key, route) do nothing`, [
        key,
        route,
        userId,
        JSON.stringify(result),
    ]);
    return result;
}
/* ---------------- audit trail ---------------- */
async function audit(opts) {
    const { q } = await Promise.resolve().then(() => __importStar(require('./db')));
    await q(`insert into api.audit_log (actor_id, actor_email, action, entity, entity_id, details, ip)
     values ($1,$2,$3,$4,$5,$6,$7)`, [
        opts.actorId,
        opts.actorEmail ?? null,
        opts.action,
        opts.entity,
        opts.entityId ?? null,
        opts.details ? JSON.stringify(opts.details) : null,
        opts.ip ?? null,
    ]);
}
function requestKey(headers) {
    const raw = headers['idempotency-key'] ?? headers['x-idempotency-key'];
    const value = Array.isArray(raw) ? raw[0] : raw;
    return typeof value === 'string' && value.trim() ? value.trim().slice(0, 200) : undefined;
}
