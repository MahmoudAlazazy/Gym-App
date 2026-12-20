"use strict";
var __importDefault = (this && this.__importDefault) || function (mod) {
    return (mod && mod.__esModule) ? mod : { "default": mod };
};
Object.defineProperty(exports, "__esModule", { value: true });
exports.createApp = createApp;
const express_1 = __importDefault(require("express"));
const fs_1 = __importDefault(require("fs"));
const path_1 = __importDefault(require("path"));
const cors_1 = __importDefault(require("cors"));
const env_1 = require("./env");
const http_1 = require("./http");
const uploads_1 = require("./routes/uploads");
const util_1 = require("./util");
const db_1 = require("./db");
const security_1 = require("./security");
const mailer_1 = require("./mailer");
const zod_1 = require("zod");
require("./routes/auth");
require("./routes/account");
require("./routes/google");
require("./routes/catalogue");
require("./routes/uploads");
require("./routes/notifications");
require("./routes/client");
require("./routes/coach");
require("./routes/nutrition");
require("./routes/admin");
require("./routes/content");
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
    /**
     * The admin console, served from this same origin.
     *
     * GitHub Pages sends its HTML with a ten minute cache and a fresh asset hash
     * on every deploy, so a page held in a cache asked for JavaScript that no
     * longer existed and rendered nothing. Here the HTML and its assets ship
     * together with the API that answers them: one origin, one deploy, and a
     * browser that asks again gets the build that is actually there.
     */
    const consoleDir = path_1.default.join(process.cwd(), 'public', 'console');
    if (fs_1.default.existsSync(consoleDir)) {
        app.use('/console', express_1.default.static(consoleDir, {
            index: 'index.html',
            maxAge: 0,
            etag: true,
            // The HTML names the hashed bundle of this exact deploy. It must never
            // be reused from a cache, or a browser asks for files that are gone.
            setHeaders: (res, filePath) => {
                if (filePath.endsWith('.html'))
                    res.setHeader('Cache-Control', 'no-store');
            },
        }));
        // A deep link such as /console/clients is the app's own route, not a file.
        app.get(['/console', '/console/*'], (_req, res) => {
            res.setHeader('Cache-Control', 'no-store');
            res.sendFile(path_1.default.join(consoleDir, 'index.html'));
        });
    }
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
    // Uploads recorded before the URL was versioned still point at the plain
    // path; serve the same file there so an old avatar or receipt keeps working.
    app.get('/api/uploads/:id', (req, res, next) => {
        (0, uploads_1.sendUpload)(String(req.params.id), res, req.headers.range).catch(next);
    });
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
        // multer refuses an oversized part before any route sees it. That is the
        // client's file being too big, not a fault on our side, and it has to say
        // so: this used to fall through to a 500.
        if (err?.code === 'LIMIT_FILE_SIZE') {
            res.status(413).json({
                error: {
                    code: 'file_too_large',
                    message: 'That file is larger than the upload limit.',
                },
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
