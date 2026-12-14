"use strict";
var __importDefault = (this && this.__importDefault) || function (mod) {
    return (mod && mod.__esModule) ? mod : { "default": mod };
};
Object.defineProperty(exports, "__esModule", { value: true });
exports.createApp = createApp;
const express_1 = __importDefault(require("express"));
const cors_1 = __importDefault(require("cors"));
const env_1 = require("./env");
const http_1 = require("./http");
const util_1 = require("./util");
const db_1 = require("./db");
const security_1 = require("./security");
const mailer_1 = require("./mailer");
const zod_1 = require("zod");
require("./routes/auth");
require("./routes/google");
require("./routes/catalogue");
require("./routes/uploads");
require("./routes/notifications");
require("./routes/client");
require("./routes/coach");
require("./routes/admin");
function createApp() {
    const app = (0, express_1.default)();
    // Render puts exactly one proxy in front of the app. Trusting an unbounded
    // chain lets a caller set X-Forwarded-For itself and choose the IP every rate
    // limiter keys on, so the hop count is fixed instead of "true".
    app.set('trust proxy', Number(process.env.TRUST_PROXY_HOPS || 1));
    app.disable('x-powered-by');
    app.use(security_1.securityHeaders);
    // Exact-match allowlist from security.ts: the API's own host, the published
    // console and the local dev servers unless CORS_ORIGINS names others.
    app.use((0, cors_1.default)({ origin: security_1.corsOriginCheck, methods: ['GET', 'HEAD', 'POST', 'PATCH', 'PUT', 'DELETE'], maxAge: 600 }));
    // Request / correlation id for every call, echoed in responses and logs.
    app.use((req, res, next) => {
        const incoming = String(req.headers['x-request-id'] || '').trim();
        req.requestId = incoming || require('crypto').randomUUID();
        res.setHeader('X-Request-Id', req.requestId);
        const started = Date.now();
        res.on('finish', () => {
            console.log(JSON.stringify({
                level: 'info',
                request_id: req.requestId,
                method: req.method,
                path: req.path,
                status: res.statusCode,
                ms: Date.now() - started,
            }));
        });
        next();
    });
    app.use(express_1.default.json({ limit: '2mb' }));
    app.use(express_1.default.urlencoded({ extended: true }));
    app.get('/', (_req, res) => {
        res.json({
            name: `${env_1.env.appName} API`,
            status: 'ok',
            docs: `${env_1.env.publicBaseUrl}/docs`,
            api_version: http_1.API_VERSION,
            openapi: `${env_1.env.publicBaseUrl}/openapi.json`,
            surfaces: {
                auth_and_shared: '/api/auth/*, /api/catalogue/*, /api/uploads/*',
                client: '/api/client/*',
                coach: '/api/coach/*',
                super_admin: '/api/admin/*',
            },
        });
    });
    app.get('/docs', (_req, res) => {
        res.setHeader('Content-Security-Policy', (0, security_1.docsCsp)());
        res.type('html').send((0, http_1.docsHtml)());
    });
    app.get('/openapi.json', (_req, res) => {
        res.json((0, http_1.buildOpenApi)());
    });
    const health = async (_req, res) => {
        res.json({
            status: 'ok',
            db: (await (0, db_1.ping)()) ? 'up' : 'down',
            email_transport: (0, mailer_1.mailMode)(),
            google_signin: env_1.env.googleClientIds.length ? 'configured' : 'not_configured',
            time: new Date().toISOString(),
        });
    };
    app.get('/api/health', health);
    app.get(`/api/${http_1.API_VERSION}/health`, health);
    (0, http_1.registerRoutes)(app);
    app.use((req, res) => {
        res.status(404).json({
            error: { code: 'not_found', message: `No route ${req.method} ${req.path}` },
            meta: { request_id: req.requestId ?? null },
        });
    });
    app.use((err, _req, res, _next) => {
        if (err instanceof zod_1.ZodError) {
            res.status(400).json({
                error: {
                    code: 'validation_failed',
                    message: 'Some fields are not valid.',
                    details: err.issues.map((i) => ({ field: i.path.join('.'), message: i.message })),
                },
                meta: { request_id: _req.requestId ?? null },
            });
            return;
        }
        if (err instanceof util_1.ApiError) {
            res.status(err.status).json({
                error: { code: err.code, message: err.message, details: err.details },
                meta: { request_id: _req.requestId ?? null },
            });
            return;
        }
        if (err?.type === 'entity.too.large') {
            res.status(413).json({ error: { code: 'payload_too_large', message: 'Body too large' }, meta: { request_id: _req.requestId ?? null } });
            return;
        }
        console.error('[api] unhandled error', err);
        res.status(500).json({
            error: { code: 'internal_error', message: 'Something went wrong on our side.' },
            meta: { request_id: _req.requestId ?? null },
        });
    });
    return app;
}
