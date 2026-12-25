/**
 * The one door to the API, tested where it has actually failed.
 *
 * Every screen reads through `apiRequest`, so its four hard cases are the
 * console's four hard cases: an expired access token, a token the server
 * refuses, a sleeping instance that answers with a page instead of JSON, and a
 * network that never answers at all. Each one used to reach a screen as a
 * technical string or as an empty list that looked like "there is nothing here".
 */
import { test, beforeEach } from 'node:test';
import assert from 'node:assert/strict';

/** A local storage the tests control, and a window for the module to read. */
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
  globalThis.Event = globalThis.Event ?? class {
    constructor(type) {
      this.type = type;
    }
  };
  return { store, events };
}

let api;
let window;

beforeEach(async () => {
  window = installWindow();
  // A fresh module each time: the token and refresh promise live in module state.
  api = await import(`../.test-build/lib/api.js?case=${Math.random()}`);
});

function json(body, status = 200) {
  return new Response(JSON.stringify(body), { status, headers: { 'content-type': 'application/json' } });
}

test('a good answer is unwrapped from the envelope', async () => {
  globalThis.fetch = async () => json({ data: { items: [1, 2] } });
  api.storeToken('access-1');
  const result = await api.apiRequest('/api/v1/admin/coach-earnings');
  assert.deepEqual(result, { items: [1, 2] });
});

test('an expired access token is refreshed once and the request repeats', async () => {
  const seen = [];
  let calls = 0;
  globalThis.fetch = async (url, init = {}) => {
    calls += 1;
    if (String(url).includes('/auth/refresh')) {
      return json({ data: { access_token: 'access-2', refresh_token: 'refresh-2' } });
    }
    const headers = new Headers(init.headers);
    seen.push(headers.get('authorization'));
    return calls === 1 ? json({ error: { code: 'expired', message: 'expired' } }, 401) : json({ data: { ok: true } });
  };
  api.storeToken('access-1');
  api.storeRefreshToken('refresh-1');
  const result = await api.apiRequest('/api/v1/admin/overview');
  assert.equal(calls, 3, 'the first request, the refresh, and the repeat');
  assert.equal(api.storedToken(), 'access-2');
  assert.deepEqual(seen, ['Bearer access-1', 'Bearer access-2']);
  assert.deepEqual(result, { ok: true });
});

test('a token the server refuses ends the session instead of showing an error', async () => {
  globalThis.fetch = async () => json({ error: { code: 'unauthorized', message: 'no' } }, 401);
  api.storeToken('access-1');
  api.storeRefreshToken('refresh-1');
  await assert.rejects(() => api.apiRequest('/api/v1/admin/overview'), (error) => error.status === 401);
  assert.equal(api.storedToken(), null);
  assert.equal(api.storedRefreshToken(), null);
  assert.ok(window.events.includes(api.UNAUTHORIZED_EVENT), 'the shell is told to send him to sign in');
});

test('a page that is not JSON is an ApiError, not a parse crash', async () => {
  globalThis.fetch = async () =>
    new Response('<html>Bad gateway</html>', { status: 502, headers: { 'content-type': 'text/html' } });
  api.storeToken('access-1');
  await assert.rejects(
    () => api.apiRequest('/api/v1/admin/overview'),
    (error) => error.status === 502 && error.code === 'unreadable_response' && /not JSON/.test(error.message),
  );
});

test('a network that refuses the call is an ApiError with a message a screen can show', async () => {
  globalThis.fetch = async () => {
    throw new TypeError('fetch failed');
  };
  api.storeToken('access-1');
  await assert.rejects(
    () => api.apiRequest('/api/v1/admin/overview'),
    (error) => error.code === 'network_error' && /fetch failed/.test(error.message),
  );
});
