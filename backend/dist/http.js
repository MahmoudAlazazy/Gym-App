"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.API_VERSION = exports.routes = exports.TAG_ORDER = void 0;
exports.versionedPath = versionedPath;
exports.requestId = requestId;
exports.envelope = envelope;
exports.route = route;
exports.registerRoutes = registerRoutes;
exports.buildOpenApi = buildOpenApi;
exports.docsHtml = docsHtml;
exports.parsePagination = parsePagination;
const env_1 = require("./env");
const util_1 = require("./util");
const auth_1 = require("./auth");
exports.TAG_ORDER = ['Auth', 'Catalogue', 'Uploads', 'Notifications', 'Content', 'Client', 'Coach', 'Super Admin'];
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
exports.routes = [];
/** Every route is versioned: /api/client/... is served at /api/v1/client/... */
exports.API_VERSION = 'v1';
function versionedPath(path) {
    return path.replace(/^\/api\//, `/api/${exports.API_VERSION}/`);
}
/** Request id, echoed in the meta block and in the X-Request-Id header. */
function requestId(req) {
    return (req && req.requestId) || 'unknown';
}
function envelope(result, req) {
    return { data: result, meta: { request_id: requestId(req), api_version: exports.API_VERSION } };
}
/** Validate with unknown fields refused (no mass assignment). */
function parseStrict(schema, value) {
    const strict = schema.strict ? schema.strict() : schema;
    return strict.parse(value ?? {});
}
function route(spec) {
    exports.routes.push(spec);
}
const AUTH_LABEL = {
    public: 'No token needed',
    any: 'Any signed-in account',
    client: 'Client accounts only',
    coach: 'Coach accounts only (approval not required)',
    'coach-approved': 'Coach accounts only, and the coach must be approved by an admin',
    admin: 'Super admin only',
};
function checkRole(user, auth, path) {
    if (auth === 'public' || auth === 'any')
        return;
    const needed = auth === 'admin' ? 'admin' : auth === 'client' ? 'client' : 'coach';
    if (needed && user.role !== needed) {
        throw new util_1.ApiError(403, 'role_forbidden', `This endpoint belongs to the ${needed === 'admin' ? 'super admin' : needed} API. Your token has role "${user.role}", so ${path} is refused.`, { required_role: needed, your_role: user.role, surface: path.split('/')[2] ?? null });
    }
    if (auth === 'coach-approved' && user.coach_status !== 'approved') {
        throw new util_1.ApiError(403, 'coach_not_approved', 'Your coach account is waiting for admin approval, so coach actions are blocked until then.', { coach_status: user.coach_status ?? 'pending' });
    }
}
function registerRoutes(app) {
    for (const spec of exports.routes) {
        const handler = async (req, res, next) => {
            try {
                const user = await (0, auth_1.userFromRequest)(req);
                if (spec.auth !== 'public' && !user) {
                    throw new util_1.ApiError(401, 'unauthorized', 'This endpoint needs a Bearer access token');
                }
                if (user)
                    checkRole(user, spec.auth, spec.path);
                const body = spec.body ? parseStrict(spec.body, req.body) : req.body;
                const query = spec.query ? parseStrict(spec.query, req.query) : req.query;
                const params = spec.params ? parseStrict(spec.params, req.params) : req.params;
                // A path id that is not a uuid cannot name a row. Saying so is a miss, not
                // a server fault, and it keeps a non-uuid out of Postgres, where the cast
                // error surfaced as a 500.
                if (!spec.params && params && typeof params.id === 'string' && !UUID.test(params.id)) {
                    throw new util_1.ApiError(404, 'not_found', `No resource with id "${params.id}".`);
                }
                const result = await spec.handler({ req, res, user, body, query, params });
                if (res.headersSent)
                    return;
                if (result && typeof result === 'object' && '__status' in result && '__body' in result) {
                    res.status(Number(result.__status)).json(result.__body);
                    return;
                }
                if (result === undefined || result === null) {
                    res.status(204).end();
                    return;
                }
                res.status(200).json(envelope(result, req));
            }
            catch (err) {
                next(err);
            }
        };
        app[spec.method](versionedPath(spec.path), handler);
    }
}
/* ---------- OpenAPI generation ---------- */
function zodToSchema(schema) {
    if (!schema)
        return undefined;
    const def = schema._def;
    const typeName = def?.typeName ?? '';
    switch (typeName) {
        case 'ZodString': {
            const out = { type: 'string' };
            for (const check of def.checks ?? []) {
                if (check.kind === 'min')
                    out.minLength = check.value;
                if (check.kind === 'max')
                    out.maxLength = check.value;
                if (check.kind === 'email')
                    out.format = 'email';
                if (check.kind === 'url')
                    out.format = 'uri';
                if (check.kind === 'regex')
                    out.pattern = String(check.regex);
            }
            return out;
        }
        case 'ZodNumber': {
            const out = { type: def.checks?.some((c) => c.kind === 'int') ? 'integer' : 'number' };
            for (const check of def.checks ?? []) {
                if (check.kind === 'min')
                    out.minimum = check.value;
                if (check.kind === 'max')
                    out.maximum = check.value;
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
        case 'ZodNullable':
        case 'ZodDefault':
        case 'ZodEffects':
            return zodToSchema(def.innerType ?? def.schema) ?? {};
        case 'ZodObject': {
            const shape = def.shape();
            const properties = {};
            const required = [];
            for (const key of Object.keys(shape)) {
                properties[key] = zodToSchema(shape[key]) ?? {};
                const t = shape[key]._def?.typeName;
                if (t !== 'ZodOptional' && t !== 'ZodDefault')
                    required.push(key);
            }
            return { type: 'object', properties, ...(required.length ? { required } : {}) };
        }
        case 'ZodUnion':
            return { anyOf: def.options.map((o) => zodToSchema(o)) };
        case 'ZodRecord':
            return { type: 'object', additionalProperties: true };
        default:
            return {};
    }
}
function pathParams(path) {
    return Array.from(path.matchAll(/\{([^}]+)\}/g)).map((m) => m[1]);
}
function buildOpenApi() {
    const paths = {};
    for (const spec of exports.routes) {
        const oaPath = versionedPath(spec.path).replace(/:([A-Za-z0-9_]+)/g, '{$1}');
        const item = (paths[oaPath] = paths[oaPath] ?? {});
        const params = pathParams(oaPath).map((name) => ({
            name,
            in: 'path',
            required: true,
            schema: { type: 'string' },
        }));
        if (spec.query) {
            const qs = zodToSchema(spec.query);
            for (const [name, schema] of Object.entries((qs?.properties ?? {}))) {
                params.push({
                    name,
                    in: 'query',
                    required: Array.isArray(qs?.required) && qs.required.includes(name),
                    schema,
                });
            }
        }
        const responses = { '200': { description: 'Success' } };
        for (const [code, description] of Object.entries(spec.responses ?? {})) {
            responses[code] = { description };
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
            title: `${env_1.env.appName} API`,
            version: '1.0.0',
            description: [
                `Backend for the ${env_1.env.appName} client app and coach app.`,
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
            ].join('\n'),
        },
        servers: [{ url: env_1.env.publicBaseUrl }],
        tags: exports.TAG_ORDER.map((name) => ({
            name,
            description: name === 'Auth'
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
        },
        paths,
    };
}
function docsHtml() {
    return `<!doctype html>
<html>
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1" />
  <title>${env_1.env.appName} API - Swagger</title>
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
  <div class="fitclub-header"><b>${env_1.env.appName} API</b><span>client · coach · super admin</span></div>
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
        const order = ${JSON.stringify(exports.TAG_ORDER)};
        const ia = order.indexOf(a), ib = order.indexOf(b);
        return (ia < 0 ? 99 : ia) - (ib < 0 ? 99 : ib);
      },
      operationsSorter: 'method'
    });
  </script>
</body>
</html>`;
}
function parsePagination(query) {
    return (0, util_1.pagination)(query ?? {});
}
