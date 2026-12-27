import { Express, NextFunction, Request, Response } from 'express';
import { z } from 'zod';
import { env } from './env';
import { ApiError, pagination } from './util';
import { AuthUser, Role, authSource, userFromRequest } from './auth';
import { corsOrigins } from './security';
import { signUploadUrls } from './security';
import { assertClientAccess } from './plans';
import { cached } from './cache';

export type Tag = 'Auth' | 'Catalogue' | 'Uploads' | 'Notifications' | 'Content' | 'Client' | 'Coach' | 'Super Admin';
export const TAG_ORDER: Tag[] = ['Auth', 'Client', 'Coach', 'Super Admin', 'Catalogue', 'Content', 'Notifications', 'Uploads'];

export type AuthLevel = 'public' | 'any' | 'client' | 'coach' | 'coach-approved' | 'admin';

export interface Ctx {
  req: Request;
  res: Response;
  user: AuthUser | null;
  body: any;
  query: any;
  params: any;
}

export interface RouteSpec {
  method: 'get' | 'post' | 'patch' | 'put' | 'delete';
  path: string;
  tag: Tag;
  summary: string;
  description?: string;
  auth: AuthLevel;
  body?: z.ZodTypeAny;
  query?: z.ZodTypeAny;
  params?: z.ZodTypeAny;
  responses?: Record<string, string>;
  /**
   * Seconds this answer may be reused for every caller.
   *
   * Only for a route whose answer is the same for everyone and changes when an
   * admin edits it: catalogue rows and content pages. A per-user answer is
   * never cached, because the cache is keyed by the route, not by the caller.
   */
  cacheTtlMs?: number;
  handler: (ctx: Ctx) => Promise<any>;
}

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

export const routes: RouteSpec[] = [];

/**
 * Every route is versioned: /api/client/... is served at /api/v1/client/...
 * The unversioned path keeps answering as an alias (see registerRoutes), and
 * only the versioned path is documented.
 */
export const API_VERSION = 'v1';
export function versionedPath(path: string): string {
  return path.replace(/^\/api\//, `/api/${API_VERSION}/`);
}

/** Request id, echoed in the meta block and in the X-Request-Id header. */
export function requestId(req: any): string {
  return (req && req.requestId) || 'unknown';
}

export function envelope(result: any, req: any) {
  // A file URL leaves the API already signed, so a bare one is refused at the
  // file endpoint. Doing it here means every route inherits it.
  return {
    data: signUploadUrls(result),
    meta: { request_id: requestId(req), api_version: API_VERSION },
  };
}

/** Validate with unknown fields refused (no mass assignment). */
function parseStrict<T>(schema: z.ZodTypeAny, value: unknown): T {
  const strict = (schema as any).strict ? (schema as any).strict() : schema;
  return strict.parse(value ?? {}) as T;
}

export function route(spec: RouteSpec): void {
  routes.push(spec);
}

const AUTH_LABEL: Record<AuthLevel, string> = {
  public: 'No token needed',
  any: 'Any signed-in account',
  client: 'Client accounts only',
  coach: 'Coach accounts only (approval not required)',
  'coach-approved': 'Coach accounts only, and the coach must be approved by an admin',
  admin: 'Super admin only',
};

/**
 * The client endpoints that stay open while a trial has ended.
 *
 * Browsing coaches and buying a plan are how a client comes back; everything
 * that serves the club's own material is closed until he does.
 */
const CLIENT_OPEN_PATHS = new Set([
  '/api/client/home',
  '/api/client/plan',
  '/api/client/plan/subscribe',
  '/api/client/coaches',
  '/api/client/coaches/:id',
  '/api/client/coaches/:id/plans',
  '/api/client/subscriptions',
  '/api/client/subscriptions/:id/cancel',
]);

function checkRole(user: AuthUser, auth: AuthLevel, path: string): void {
  if (auth === 'public' || auth === 'any') return;
  const needed: Role | null = auth === 'admin' ? 'admin' : auth === 'client' ? 'client' : 'coach';
  if (needed && user.role !== needed) {
    throw new ApiError(
      403,
      'role_forbidden',
      `This endpoint belongs to the ${needed === 'admin' ? 'super admin' : needed} API. Your token has role "${user.role}", so ${path} is refused.`,
      { required_role: needed, your_role: user.role, surface: path.split('/')[2] ?? null },
    );
  }
  if (auth === 'coach-approved' && user.coach_status !== 'approved') {
    throw new ApiError(
      403,
      'coach_not_approved',
      'Your coach account is waiting for admin approval, so coach actions are blocked until then.',
      { coach_status: user.coach_status ?? 'pending' },
    );
  }
}

export function registerRoutes(app: Express): void {
  for (const spec of routes) {
    const handler = async (req: Request, res: Response, next: NextFunction) => {
      try {
      const user = await userFromRequest(req);
      // Kept on the request so a fault can name the account it happened to.
      (req as any).userId = user?.id ?? null;
      if (spec.auth !== 'public' && !user) {
        throw new ApiError(401, 'unauthorized', 'This endpoint needs a Bearer access token');
      }
      // A cookie session is sent by the browser itself, so another site could
      // make the browser spend an admin's session on a write. A Bearer session
      // cannot be borrowed that way: no other site holds the token. So the
      // origin is checked for cookie writes, and only for them.
      if (user && authSource(req) === 'cookie' && !['GET', 'HEAD', 'OPTIONS'].includes(req.method)) {
        const origin = String(req.headers.origin || '').replace(/\/+$/, '');
        const allowed = corsOrigins();
        const known = allowed === 'reflect-any' ? true : origin !== '' && allowed.includes(origin);
        if (!known) {
          throw new ApiError(403, 'csrf_origin', 'A cookie session may only write from a known origin.');
        }
      }
      if (user) checkRole(user, spec.auth, spec.path);
      // A client whose trial has ended and who has bought no plan keeps his
      // coach directory and his way to pay; the club's own content is closed.
      if (user && spec.auth === 'client' && !CLIENT_OPEN_PATHS.has(spec.path)) {
        await assertClientAccess(user.id);
      }
      const body = spec.body ? parseStrict<any>(spec.body, req.body) : req.body;
      const query = spec.query ? parseStrict<any>(spec.query, req.query) : req.query;
      const params = spec.params ? parseStrict<any>(spec.params, req.params) : req.params;
      // A path id that is not a uuid cannot name a row. Saying so is a miss, not
      // a server fault, and it keeps a non-uuid out of Postgres, where the cast
      // error surfaced as a 500.
      if (!spec.params && params && typeof params.id === 'string' && !UUID.test(params.id)) {
        throw new ApiError(404, 'not_found', `No resource with id "${params.id}".`);
      }
      const call = () => spec.handler({ req, res, user, body, query, params });
      // Shared answers only: a route that reads who is asking must not be
      // served from a cache that another account filled.
      const shareable = Boolean(spec.cacheTtlMs) && req.method === 'GET';
      const result = shareable
        ? await cached(`${spec.path}|${JSON.stringify({ query, params })}`, Number(spec.cacheTtlMs), call)
        : await call();
      if (res.headersSent) return;
      if (result && typeof result === 'object' && '__status' in result && '__body' in result) {
        res.status(Number((result as any).__status)).json((result as any).__body);
        return;
      }
      if (result === undefined || result === null) {
        res.status(204).end();
        return;
      }
      res.status(200).json(envelope(result, req));
      } catch (err) {
        next(err);
      }
    };
    const canonical = versionedPath(spec.path);
    (app as any)[spec.method](canonical, handler);
    // The unversioned path answers too. Both shapes were in use - the apps call
    // /api/v1, and an older build calls /api - and one of them 404ing was a
    // deployment trap, not a version policy. The versioned path stays canonical:
    // it is what the OpenAPI document describes and what api_version reports.
    if (canonical !== spec.path) (app as any)[spec.method](spec.path, handler);
  }
}

/* ---------- OpenAPI generation ---------- */

function zodToSchema(schema: z.ZodTypeAny | undefined): any {
  if (!schema) return undefined;
  const def: any = (schema as any)._def;
  const typeName: string = def?.typeName ?? '';
  switch (typeName) {
    case 'ZodString': {
      const out: any = { type: 'string' };
      for (const check of def.checks ?? []) {
        if (check.kind === 'min') out.minLength = check.value;
        if (check.kind === 'max') out.maxLength = check.value;
        if (check.kind === 'email') out.format = 'email';
        if (check.kind === 'url') out.format = 'uri';
        if (check.kind === 'regex') out.pattern = String(check.regex);
      }
      return out;
    }
    case 'ZodNumber': {
      const out: any = { type: def.checks?.some((c: any) => c.kind === 'int') ? 'integer' : 'number' };
      for (const check of def.checks ?? []) {
        if (check.kind === 'min') out.minimum = check.value;
        if (check.kind === 'max') out.maximum = check.value;
      }
      return out;
    }
    case 'ZodBoolean':
      return { type: 'boolean' };
    case 'ZodArray':
      return { type: 'array', items: zodToSchema(def.type) ?? {} };
    case 'ZodEnum':
      return { type: 'string', enum: def.values };
    case 'ZodLiteral':
      return { const: def.value };
    case 'ZodOptional':
    case 'ZodEffects':
      return zodToSchema(def.innerType ?? def.schema) ?? {};
    case 'ZodNullable':
      // Nullable and default used to be dropped, so a nullable field read as
      // required and a defaulted one as if it had no default.
      return { ...(zodToSchema(def.innerType) ?? {}), nullable: true };
    case 'ZodDefault': {
      let fallback: unknown;
      try {
        fallback = typeof def.defaultValue === 'function' ? def.defaultValue() : undefined;
      } catch {
        fallback = undefined;
      }
      return { ...(zodToSchema(def.innerType) ?? {}), ...(fallback === undefined ? {} : { default: fallback }) };
    }
    case 'ZodObject': {
      const shape = def.shape();
      const properties: Record<string, any> = {};
      const required: string[] = [];
      for (const key of Object.keys(shape)) {
        properties[key] = zodToSchema(shape[key]) ?? {};
        const t = (shape[key] as any)._def?.typeName;
        if (t !== 'ZodOptional' && t !== 'ZodDefault') required.push(key);
      }
      return { type: 'object', properties, ...(required.length ? { required } : {}) };
    }
    case 'ZodUnion':
      return { anyOf: (def.options as z.ZodTypeAny[]).map((o) => zodToSchema(o)) };
    case 'ZodRecord':
      return { type: 'object', additionalProperties: true };
    default:
      return {};
  }
}

function pathParams(path: string): string[] {
  return Array.from(path.matchAll(/\{([^}]+)\}/g)).map((m) => m[1]);
}

const ENVELOPE_SCHEMA = {
  type: 'object',
  properties: {
    data: { description: 'The route payload. Absent on 204.' },
    meta: {
      type: 'object',
      properties: { request_id: { type: 'string' }, api_version: { type: 'string' } },
    },
  },
};

const ERROR_SCHEMA = {
  type: 'object',
  properties: {
    error: {
      type: 'object',
      properties: {
        code: { type: 'string' },
        message: { type: 'string' },
        details: { description: 'Field errors, or the context the guard refused on.' },
      },
    },
    meta: { type: 'object', properties: { request_id: { type: 'string' } } },
  },
};

export function buildOpenApi(): any {
  const paths: Record<string, any> = {};
  for (const spec of routes) {
    const oaPath = versionedPath(spec.path).replace(/:([A-Za-z0-9_]+)/g, '{$1}');
    const item = (paths[oaPath] = paths[oaPath] ?? {});
    const params: any[] = pathParams(oaPath).map((name) => ({
      name,
      in: 'path',
      required: true,
      schema: { type: 'string' },
    }));
    if (spec.query) {
      const qs = zodToSchema(spec.query);
      for (const [name, schema] of Object.entries((qs?.properties ?? {}) as Record<string, any>)) {
        params.push({
          name,
          in: 'query',
          required: Array.isArray(qs?.required) && qs.required.includes(name),
          schema,
        });
      }
    }
    // Every route answers inside one envelope, and every failure inside one
    // error shape. The document said "Success" and nothing else, so a generated
    // client had no type for either.
    const responses: Record<string, any> = {
      '200': { description: 'Success', content: { 'application/json': { schema: { $ref: '#/components/schemas/Envelope' } } } },
    };
    for (const [code, description] of Object.entries(spec.responses ?? {})) {
      responses[code] = { description, content: { 'application/json': { schema: { $ref: '#/components/schemas/Error' } } } };
    }
    // The document describes what the router actually answers, not only the
    // happy path: a body or a query is validated before the handler runs (400),
    // and a path id that names no row is a miss (404). A reader who calls this
    // API needs those two more often than the 200.
    if (spec.body || spec.query || spec.params) {
      responses['400'] = {
        description: 'A field did not validate; the envelope names each one',
        content: { 'application/json': { schema: { $ref: '#/components/schemas/Error' } } },
      };
    }
    if (oaPath.includes('{')) {
      responses['404'] = {
        description: 'No resource with that id, or the path names nothing',
        content: { 'application/json': { schema: { $ref: '#/components/schemas/Error' } } },
      };
    }
    if (spec.auth !== 'public') {
      responses['401'] = { description: 'Missing, invalid or expired access token' };
      responses['403'] = { description: `Refused by the role guard (${AUTH_LABEL[spec.auth]})` };
    }
    item[spec.method] = {
      tags: [spec.tag],
      summary: spec.summary,
      description: [spec.description, `**Access:** ${AUTH_LABEL[spec.auth]}`].filter(Boolean).join('\n\n'),
      operationId: `${spec.method}_${oaPath.replace(/[^A-Za-z0-9]+/g, '_').replace(/^_|_$/g, '')}`,
      ...(params.length ? { parameters: params } : {}),
      ...(spec.body
        ? { requestBody: { required: true, content: { 'application/json': { schema: zodToSchema(spec.body) } } } }
        : {}),
      responses,
      ...(spec.auth !== 'public' ? { security: [{ bearerAuth: [] }] } : { security: [] }),
    };
  }

  return {
    openapi: '3.0.3',
    info: {
      title: `${env.appName} API`,
      version: '1.0.0',
      description: [
        `Backend for the ${env.appName} client app and coach app.`,
        '',
        'The API is split into three separate surfaces, each with its own router, its own role guard and its own tag below:',
        '',
        '* **Client** - `/api/client/*` for the member app (role `client`).',
        '* **Coach** - `/api/coach/*` for the coach app (role `coach`, and the account must be approved by an admin).',
        '* **Super Admin** - `/api/admin/*` for the admin dashboard (role `admin`).',
        '',
        'Shared pieces (accounts, tokens, the exercise catalogue, uploads) sit in the **Auth**, **Catalogue** and **Uploads** groups.',
        'A token from one surface is refused on another: the guard answers `403 role_forbidden`.',
        '',
        'Sign in with `POST /api/auth/login`, then press **Authorize** and paste the `access_token`.',
        '',
        '**Versioning.** Every path here is the canonical `/api/v1/...` path. The same path without the version',
        '(`/api/...`) also answers, as an alias kept for older builds; it is deliberately not listed again, and',
        '`meta.api_version` always reports `v1`. Both answer with exactly the same body.',
        '',
        '**Shapes.** Every success is `{ data, meta }` and every failure is `{ error: { code, message, details }, meta }`,',
        'including the ones a guard produces before the handler runs.',
      ].join('\n'),
    },
    servers: [{ url: env.publicBaseUrl }],
    tags: TAG_ORDER.map((name) => ({
      name,
      description:
        name === 'Auth'
          ? 'Accounts: register, confirm the email, log in, refresh, reset the password.'
          : name === 'Catalogue'
          ? 'Read-only exercise catalogue and meal library shared by both apps.'
          : name === 'Uploads'
          ? 'Small file uploads (receipts, meal photos, form-check clips) stored by the API.'
          : name === 'Notifications'
          ? 'Notifications and device push tokens, shared by both apps.'
          : name === 'Client'
          ? 'Client app surface: /api/client/* (role client).'
          : name === 'Coach'
          ? 'Coach app surface: /api/coach/* (role coach, approved by an admin).'
          : 'Super admin surface: /api/admin/* (role admin).',
    })),
    components: {
      securitySchemes: {
        bearerAuth: { type: 'http', scheme: 'bearer', bearerFormat: 'JWT' },
      },
      schemas: {
        Envelope: ENVELOPE_SCHEMA,
        Error: ERROR_SCHEMA,
      },
    },
    paths,
  };
}

export function docsHtml(): string {
  return `<!doctype html>
<html>
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1" />
  <title>${env.appName} API - Swagger</title>
  <link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/swagger-ui-dist@5.17.14/swagger-ui.css" />
  <style>
    body { margin: 0; background: #fafafa; }
    .topbar { display: none; }
    .fitclub-header { background: #12151c; color: #fff; padding: 14px 22px; font-family: -apple-system, Segoe UI, Roboto, sans-serif; }
    .fitclub-header b { letter-spacing: .14em; font-size: 13px; }
    .fitclub-header span { color: #9aa1ad; font-size: 13px; margin-left: 10px; }
  </style>
</head>
<body>
  <div class="fitclub-header"><b>${env.appName} API</b><span>client · coach · super admin</span></div>
  <div id="swagger-ui"></div>
  <script src="https://cdn.jsdelivr.net/npm/swagger-ui-dist@5.17.14/swagger-ui-bundle.js"></script>
  <script>
    window.ui = SwaggerUIBundle({
      url: '/openapi.json',
      dom_id: '#swagger-ui',
      docExpansion: 'none',
      defaultModelsExpandDepth: -1,
      displayRequestDuration: true,
      filter: true,
      persistAuthorization: true,
      tryItOutEnabled: true,
      tagsSorter: (a, b) => {
        const order = ${JSON.stringify(TAG_ORDER)};
        const ia = order.indexOf(a), ib = order.indexOf(b);
        return (ia < 0 ? 99 : ia) - (ib < 0 ? 99 : ib);
      },
      operationsSorter: 'method'
    });
  </script>
</body>
</html>`;
}

export function parsePagination(query: any) {
  return pagination(query ?? {});
}
