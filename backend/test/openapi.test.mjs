// The document and the server agree, in both directions.
//
// A generated document is only worth reading if it is the server's own truth.
// This compares the route table the app registers with the paths the document
// describes: nothing served is undocumented, nothing documented is unserved,
// and every operation carries what a reader needs to call it.
import test from 'node:test';
import assert from 'node:assert/strict';

process.env.JWT_SECRET = process.env.JWT_SECRET || 'test-secret-that-is-long-enough-for-the-check';
process.env.NODE_ENV = 'test';

// Importing the app is what registers the routes: without it the route table is
// empty and every comparison below would pass on two empty sets.
await import('../dist/app.js');
const { routes, buildOpenApi, versionedPath } = await import('../dist/http.js');

const doc = buildOpenApi();
const METHODS = ['get', 'post', 'put', 'patch', 'delete'];

const served = new Map();
for (const spec of routes) {
  const path = versionedPath(spec.path).replace(/:([A-Za-z0-9_]+)/g, '{$1}');
  if (!served.has(path)) served.set(path, new Set());
  served.get(path).add(spec.method);
}
const documented = new Map();
for (const [path, item] of Object.entries(doc.paths ?? {})) {
  documented.set(path, new Set(Object.keys(item).filter((m) => METHODS.includes(m))));
}

test('every served operation is documented', () => {
  const missing = [];
  for (const [path, methods] of served) for (const m of methods) if (!documented.get(path)?.has(m)) missing.push(`${m.toUpperCase()} ${path}`);
  assert.deepEqual(missing, []);
});

test('every documented operation is served', () => {
  const extra = [];
  for (const [path, methods] of documented) for (const m of methods) if (!served.get(path)?.has(m)) extra.push(`${m.toUpperCase()} ${path}`);
  assert.deepEqual(extra, []);
});

test('every path is the canonical versioned one', () => {
  const unversioned = [...documented.keys()].filter((p) => !p.startsWith('/api/v1/'));
  assert.deepEqual(unversioned, []);
});

test('every operation carries a summary, a tag, its parameters, its body and its responses', () => {
  const problems = [];
  for (const [path, item] of Object.entries(doc.paths ?? {})) {
    for (const [method, op] of Object.entries(item)) {
      if (!METHODS.includes(method)) continue;
      const where = `${method.toUpperCase()} ${path}`;
      if (!op.summary) problems.push(`${where}: no summary`);
      if (!op.tags?.length) problems.push(`${where}: no tag`);
      if (!op.operationId) problems.push(`${where}: no operationId`);
      if (!op.responses?.['200'] && !op.responses?.['204']) problems.push(`${where}: no success response`);
      if (op.responses?.['200'] && !op.responses['200'].content?.['application/json']?.schema) problems.push(`${where}: 200 has no schema`);
      for (const [, response] of Object.entries(op.responses ?? {})) {
        if (response && typeof response === 'object' && 'description' in response && response.content && !response.content['application/json']?.schema) {
          problems.push(`${where}: an error response has no schema`);
          break;
        }
      }
      const pathParams = [...path.matchAll(/\{([^}]+)\}/g)].map((m) => m[1]);
      const declared = new Set((op.parameters ?? []).map((x) => x.name));
      for (const name of pathParams) if (!declared.has(name)) problems.push(`${where}: path parameter ${name} missing`);
      const spec = routes.find((r) => versionedPath(r.path).replace(/:([A-Za-z0-9_]+)/g, '{$1}') === path && r.method === method);
      if (spec?.body && !op.requestBody?.content?.['application/json']?.schema) problems.push(`${where}: body not documented`);
      if (spec?.auth === 'public' && op.security?.length) problems.push(`${where}: public route declares security`);
      if (spec?.auth !== 'public' && !op.security?.length) problems.push(`${where}: guarded route declares no security`);
    }
  }
  assert.deepEqual(problems, []);
});

test('the three surfaces are kept apart by tag', () => {
  const byPrefix = (prefix) => {
    const tags = new Set();
    for (const [path, item] of Object.entries(doc.paths ?? {})) {
      if (!path.startsWith(prefix)) continue;
      for (const [method, op] of Object.entries(item)) if (METHODS.includes(method)) for (const t of op.tags ?? []) tags.add(t);
    }
    return [...tags];
  };
  assert.deepEqual(byPrefix('/api/v1/client/'), ['Client']);
  assert.deepEqual(byPrefix('/api/v1/coach/'), ['Coach']);
  assert.deepEqual(byPrefix('/api/v1/admin/'), ['Super Admin']);
  const names = (doc.tags ?? []).map((t) => t.name);
  assert.deepEqual(names.slice(0, 3), ['Auth', 'Client', 'Coach']);
  assert.ok(names.includes('Super Admin'));
});

test('the reusable shapes are declared once', () => {
  assert.ok(doc.components?.schemas?.Envelope, 'Envelope schema');
  assert.ok(doc.components?.schemas?.Error, 'Error schema');
  assert.ok(doc.components?.securitySchemes?.bearerAuth, 'bearer scheme');
  assert.match(doc.info.description, /\/api\/v1/);
  assert.match(doc.info.description, /alias/);
});

test('every operation documents the answers the router can give', () => {
  const gaps = [];
  for (const spec of routes) {
    const path = versionedPath(spec.path).replace(/:([A-Za-z0-9_]+)/g, '{$1}');
    const op = doc.paths?.[path]?.[spec.method];
    if (!op) { gaps.push(`${spec.method} ${path}: not documented`); continue; }
    const codes = Object.keys(op.responses ?? {});
    if (!codes.includes('200')) gaps.push(`${spec.method} ${path}: no 200`);
    if ((spec.body || spec.query || spec.params) && !codes.includes('400')) gaps.push(`${spec.method} ${path}: validates but documents no 400`);
    if (path.includes('{') && !codes.includes('404')) gaps.push(`${spec.method} ${path}: takes an id but documents no 404`);
    if (spec.auth !== 'public' && (!codes.includes('401') || !codes.includes('403'))) gaps.push(`${spec.method} ${path}: guarded but documents no 401/403`);
  }
  assert.deepEqual(gaps, []);
});
