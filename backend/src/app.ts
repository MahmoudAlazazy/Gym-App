import express from 'express';
import cors from 'cors';
import { env } from './env';
import { API_VERSION, buildOpenApi, docsHtml, registerRoutes } from './http';
import { ApiError } from './util';
import { ping } from './db';
import { mailMode } from './mailer';
import { ZodError } from 'zod';

import './routes/auth';
import './routes/google';
import './routes/catalogue';
import './routes/uploads';
import './routes/notifications';
import './routes/client';
import './routes/coach';
import './routes/admin';

export function createApp() {
  const app = express();
  app.set('trust proxy', true);
  app.disable('x-powered-by');

  const origins = env.corsOrigins === '*' ? '*' : env.corsOrigins.split(',').map((o) => o.trim());
  app.use(cors({ origin: origins === '*' ? true : origins }));
  // Request / correlation id for every call, echoed in responses and logs.
  app.use((req: any, res, next) => {
    const incoming = String(req.headers['x-request-id'] || '').trim();
    req.requestId = incoming || require('crypto').randomUUID();
    res.setHeader('X-Request-Id', req.requestId);
    const started = Date.now();
    res.on('finish', () => {
      console.log(
        JSON.stringify({
          level: 'info',
          request_id: req.requestId,
          method: req.method,
          path: req.originalUrl,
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

  app.get('/docs', (_req, res) => {
    res.type('html').send(docsHtml());
  });

  app.get('/openapi.json', (_req, res) => {
    res.json(buildOpenApi());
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

  registerRoutes(app);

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
    if (err?.type === 'entity.too.large') {
      res.status(413).json({ error: { code: 'payload_too_large', message: 'Body too large' }, meta: { request_id: (_req as any).requestId ?? null } });
      return;
    }
    console.error('[api] unhandled error', err);
    res.status(500).json({
      error: { code: 'internal_error', message: 'Something went wrong on our side.' },
      meta: { request_id: (_req as any).requestId ?? null },
    });
  });

  return app;
}
