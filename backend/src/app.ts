import express from 'express';
import fs from 'fs';
import path from 'path';
import cors from 'cors';
import { env } from './env';
import { API_VERSION, buildOpenApi, docsHtml, registerRoutes } from './http';
import { sendUpload } from './routes/uploads';
import { ApiError } from './util';
import { ping } from './db';
import { consoleCsp, consoleScriptHashes, corsOriginCheck, docsCsp, securityHeaders } from './security';
import { mailMode } from './mailer';
import { ZodError } from 'zod';

import './routes/auth';
import './routes/account';
import './routes/google';
import './routes/catalogue';
import './routes/programs';
import './routes/uploads';
import './routes/notifications';
import './routes/client';
import './routes/coach';
import './routes/nutrition';
import './routes/admin';
import './routes/content';
import { logError } from './errors';
import { observe, renderMetrics } from './metrics';

export function createApp() {
  const app = express();
  // Render puts exactly one proxy in front of the app. Trusting an unbounded
  // chain lets a caller set X-Forwarded-For itself and choose the IP every rate
  // limiter keys on, so the hop count is fixed instead of "true".
  app.set('trust proxy', Number(process.env.TRUST_PROXY_HOPS || 1));
  app.disable('x-powered-by');

  app.use(securityHeaders);
  // Exact-match allowlist from security.ts: the API's own host, the published
  // console and the local dev servers unless CORS_ORIGINS names others.
  app.use(
    cors({
      origin: corsOriginCheck,
      methods: ['GET', 'HEAD', 'POST', 'PATCH', 'PUT', 'DELETE'],
      maxAge: 600,
      // The console's session is a cookie now, so a cross-origin console (the
      // Pages mirror) has to be allowed to send it.
      credentials: true,
    }),
  );
  // Request / correlation id for every call, echoed in responses and logs.
  app.use((req: any, res, next) => {
    const incoming = String(req.headers['x-request-id'] || '').trim();
    req.requestId = incoming || require('crypto').randomUUID();
    res.setHeader('X-Request-Id', req.requestId);
    const started = Date.now();
    res.on('finish', () => {
      observe(req.method, req.path, res.statusCode, Date.now() - started);
      console.log(
        JSON.stringify({
          level: 'info',
          request_id: req.requestId,
          method: req.method,
          path: req.path,
          status: res.statusCode,
          ms: Date.now() - started,
        }),
      );
    });
    next();
  });
  app.use(express.json({ limit: '2mb' }));
  app.use(express.urlencoded({ extended: true }));

  app.get('/', (_req, res) => {
    res.json({
      name: `${env.appName} API`,
      status: 'ok',
      docs: `${env.publicBaseUrl}/docs`,
      api_version: API_VERSION,
      openapi: `${env.publicBaseUrl}/openapi.json`,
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
  const consoleDir = path.join(process.cwd(), 'public', 'console');
  if (fs.existsSync(consoleDir)) {
    // The console document carries a session in local storage, so it gets the
    // same treatment as /docs: a policy of its own, with its inline boot script
    // allowed by hash. The hashes come from the build on disk, so the header and
    // the document cannot drift.
    const consolePolicy = consoleCsp(consoleScriptHashes(consoleDir), env.publicBaseUrl);
    app.use(
      '/console',
      express.static(consoleDir, {
        index: 'index.html',
        maxAge: 0,
        etag: true,
        // The HTML names the hashed bundle of this exact deploy. It must never
        // be reused from a cache, or a browser asks for files that are gone.
        setHeaders: (res, filePath) => {
          res.setHeader('Content-Security-Policy', consolePolicy);
          if (filePath.endsWith('.html')) res.setHeader('Cache-Control', 'no-store');
        },
      }),
    );
    // A deep link such as /console/clients is the app's own route, not a file.
    app.get(['/console', '/console/*'], (_req, res) => {
      res.setHeader('Cache-Control', 'no-store');
      res.setHeader('Content-Security-Policy', consolePolicy);
      res.sendFile(path.join(consoleDir, 'index.html'));
    });
  }

  app.get('/docs', (_req, res) => {
    res.setHeader('Content-Security-Policy', docsCsp());
    res.type('html').send(docsHtml());
  });

  app.get('/openapi.json', (_req, res) => {
    res.json(buildOpenApi());
  });

  /**
   * The numbers a monitor scrapes, in the Prometheus text format.
   *
   * Off unless METRICS_TOKEN is set: traffic shape and job depth are
   * infrastructure, and this API is on the public internet. The comparison is
   * constant time, so the token cannot be guessed a character at a time.
   */
  app.get('/metrics', async (req, res) => {
    const expected = (process.env.METRICS_TOKEN || '').trim();
    if (!expected) {
      res.status(404).json({ error: { code: 'not_found', message: 'No route GET /metrics' } });
      return;
    }
    const given = String(req.headers.authorization || '').replace(/^Bearer\s+/i, '').trim();
    const crypto = require('crypto');
    const a = crypto.createHash('sha256').update(given).digest();
    const b = crypto.createHash('sha256').update(expected).digest();
    if (given.length === 0 || !crypto.timingSafeEqual(a, b)) {
      res.status(401).json({ error: { code: 'unauthorized', message: 'A bearer token is required.' } });
      return;
    }
    res.type('text/plain; version=0.0.4').send(await renderMetrics());
  });

  const health = async (_req: any, res: any) => {
    res.json({
      status: 'ok',
      db: (await ping()) ? 'up' : 'down',
      email_transport: mailMode(),
      google_signin: env.googleClientIds.length ? 'configured' : 'not_configured',
      time: new Date().toISOString(),
    });
  };
  app.get('/api/health', health);
  app.get(`/api/${API_VERSION}/health`, health);
  // Readiness answers for the database: a process that cannot reach Postgres is
  // alive but cannot serve, and a 200 with `db: down` inside told every monitor
  // the opposite.
  const ready = async (_req: any, res: any) => {
    const up = await ping();
    res.status(up ? 200 : 503).json({ status: up ? 'ready' : 'not_ready', db: up ? 'up' : 'down' });
  };
  app.get('/api/health/ready', ready);
  app.get(`/api/${API_VERSION}/health/ready`, ready);

  registerRoutes(app);

  // Uploads recorded before the URL was versioned still point at the plain
  // path; serve the same file there so an old avatar or receipt keeps working.
  app.get('/api/uploads/:id', (req, res, next) => {
    sendUpload(String(req.params.id), res, req.headers.range, req.query as any).catch(next);
  });

  app.use((req: any, res) => {
    res.status(404).json({
      error: { code: 'not_found', message: `No route ${req.method} ${req.path}` },
      meta: { request_id: req.requestId ?? null },
    });
  });

  app.use((err: any, _req: express.Request, res: express.Response, _next: express.NextFunction) => {
    if (err instanceof ZodError) {
      res.status(400).json({
        error: {
          code: 'validation_failed',
          message: 'Some fields are not valid.',
          details: err.issues.map((i) => ({ field: i.path.join('.'), message: i.message })),
        },
        meta: { request_id: (_req as any).requestId ?? null },
      });
      return;
    }
    if (err instanceof ApiError) {
      res.status(err.status).json({
        error: { code: err.code, message: err.message, details: err.details },
        meta: { request_id: (_req as any).requestId ?? null },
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
        meta: { request_id: (_req as any).requestId ?? null },
      });
      return;
    }
    if (err?.type === 'entity.too.large') {
      res.status(413).json({ error: { code: 'payload_too_large', message: 'Body too large' }, meta: { request_id: (_req as any).requestId ?? null } });
      return;
    }
    // Written down before it is answered: the response carries the request id,
    // and this row is what that id points at.
    logError({
      message: err?.message || String(err),
      stack: err?.stack ?? null,
      method: (_req as any).method,
      route: (_req as any).originalUrl || (_req as any).url,
      status: 500,
      requestId: (_req as any).requestId ?? null,
      userId: (_req as any).userId ?? null,
    });
    console.error('[api] unhandled error', err);
    res.status(500).json({
      error: { code: 'internal_error', message: 'Something went wrong on our side.' },
      meta: { request_id: (_req as any).requestId ?? null },
    });
  });

  return app;
}
