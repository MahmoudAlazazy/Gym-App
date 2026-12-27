/**
 * The one door to the API, tested where it has actually failed.
 *
 * Every screen reads through `apiRequest`, so its hard cases are the console's
 * hard cases: an expired session, a session the server refuses, a sleeping
 * instance that answers with a page instead of JSON, and a network that never
 * answers. Each one used to reach a screen as a technical string or as an empty
 * list that looked like "there is nothing here".
 *
 * The session itself is a cookie the page cannot read, so what these tests check
 * is that every call carries it and that no token is kept anywhere in the page.
 */
import { test, beforeEach } from 'node:test';
import assert from 'node:assert/strict';

function installWindow() {
  const store = new Map();
  const events = [];
  globalThis.window = {
    location: { pathname: '/console/receipts', origin: 'https://api.test' },
    localStorage: {
      getItem: (key) => (store.has(key) ? store.get(key) : null),
      setItem: (key, value) => store.set(key, String(value)),
      removeItem: (key) => store.delete(key),
    },
    dispatchEvent: (event) => {
      events.push(event.type);
      return true;
    },
  };
  return { store, events };
}

let api;
let window;

beforeEach(async () => {
  window = installWindow();
  api = await import(`../.test-build/lib/api.js?case=${Math.random()}`);
});

function json(body, status = 200) {
  return new Response(JSON.stringify(body), { status, headers: { 'content-type': 'application/json' } });
}

test('a good answer is unwrapped from the envelope', async () => {
  globalThis.fetch = async () => json({ data: { items: [1, 2] } });
  const result = await api.apiRequest('/api/v1/admin/coach-earnings');
  assert.deepEqual(result, { items: [1, 2] });
});

test('every call carries the cookie and never an Authorization header', async () => {
  const seen = [];
  globalThis.fetch = async (_url, init = {}) => {
    seen.push({ credentials: init.credentials, auth: new Headers(init.headers).get('authorization') });
    return json({ data: { ok: true } });
  };
  await api.apiRequest('/api/v1/admin/overview');
  assert.deepEqual(seen, [{ credentials: 'include', auth: null }]);
});

test('a 401 asks for a new session once and repeats the request', async () => {
  let calls = 0;
  const urls = [];
  globalThis.fetch = async (url) => {
    calls += 1;
    urls.push(String(url));
    if (String(url).includes('/auth/refresh')) return json({ data: { access_token: 'fresh' } });
    return calls === 1 ? json({ error: { code: 'expired', message: 'expired' } }, 401) : json({ data: { ok: true } });
  };
  const result = await api.apiRequest('/api/v1/admin/overview');
  assert.equal(calls, 3, 'the request, the refresh, and the repeat');
  assert.ok(urls[1].endsWith('/api/v1/auth/refresh'));
  assert.deepEqual(result, { ok: true });
});

test('a session the server refuses ends here instead of showing an error', async () => {
  globalThis.fetch = async () => json({ error: { code: 'unauthorized', message: 'no' } }, 401);
  await assert.rejects(() => api.apiRequest('/api/v1/admin/overview'), (error) => error.status === 401);
  assert.ok(window.events.includes(api.UNAUTHORIZED_EVENT), 'the shell is told to send him to sign in');
});

test('a page that is not JSON is an ApiError, not a parse crash', async () => {
  globalThis.fetch = async () =>
    new Response('<html>Bad gateway</html>', { status: 502, headers: { 'content-type': 'text/html' } });
  await assert.rejects(
    () => api.apiRequest('/api/v1/admin/overview'),
    (error) => error.status === 502 && error.code === 'unreadable_response' && /not JSON/.test(error.message),
  );
});

test('a network that refuses the call is an ApiError with a message a screen can show', async () => {
  globalThis.fetch = async () => {
    throw new TypeError('fetch failed');
  };
  await assert.rejects(
    () => api.apiRequest('/api/v1/admin/overview'),
    (error) => error.code === 'network_error' && /fetch failed/.test(error.message),
  );
});

test('the page keeps no token, only the name it was told', async () => {
  api.storeIdentity({ userId: 'u1', email: 'a@b.test', fullName: 'A', role: 'admin' });
  const stored = [...window.store.entries()].map(([key, value]) => `${key}=${value}`);
  assert.equal(stored.length, 1);
  assert.match(stored[0], /^fitclub\.admin\.identity=/);
  assert.doesNotMatch(stored[0], /token/i);
  api.clearSession();
  assert.equal(window.store.size, 0);
});
