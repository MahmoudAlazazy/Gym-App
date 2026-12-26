// Security regression tests. Each block is one control the audit added or
// repaired, written so it fails if the control is removed.
import test from 'node:test';
import assert from 'node:assert/strict';
import bcrypt from 'bcryptjs';
import { bootApp, call, makeDb, token, JWT_SECRET } from './helpers.mjs';
import { detectMime, sniffMatches } from '../dist/files.js';
import { resetRateLimits } from '../dist/ratelimit.js';

process.env.JWT_SECRET = JWT_SECRET;
process.env.NODE_ENV = 'test';
process.env.CORS_ORIGINS = 'https://console.example';

const CLIENT = { id: '11111111-1111-1111-1111-111111111111', email: 'c@example.com', role: 'client', status: 'active', full_name: 'C', coach_status: null, token_version: 0 };
const ADMIN = { ...CLIENT, id: '22222222-2222-2222-2222-222222222222', role: 'admin', email: 'a@example.com' };

function userRows(user) {
  return [{ match: 'from api.users u', rows: [user] }];
}

test('every response carries the security headers', async () => {
  const { server, base } = await bootApp(makeDb());
  try {
    const res = await call(base, '/api/v1/health');
    assert.equal(res.status, 200);
    assert.equal(res.headers.get('x-content-type-options'), 'nosniff');
    assert.equal(res.headers.get('x-frame-options'), 'DENY');
    assert.equal(res.headers.get('referrer-policy'), 'no-referrer');
    assert.equal(res.headers.get('x-powered-by'), null);
  } finally {
    server.close();
  }
});

test('CORS answers only the configured origin', async () => {
  const { server, base } = await bootApp(makeDb());
  try {
    const allowed = await call(base, '/api/v1/health', { headers: { Origin: 'https://console.example' } });
    assert.equal(allowed.headers.get('access-control-allow-origin'), 'https://console.example');

    const stranger = await call(base, '/api/v1/health', { headers: { Origin: 'https://evil.example' } });
    assert.equal(stranger.headers.get('access-control-allow-origin'), null);
  } finally {
    server.close();
  }
});

test('a token signed with another secret is refused', async () => {
  const { server, base } = await bootApp(makeDb(userRows(CLIENT)));
  try {
    const res = await call(base, '/api/v1/auth/me', { token: token({ sub: CLIENT.id }, 'dev-only-secret-change-me') });
    assert.equal(res.status, 401);
    assert.equal(res.json.error.code, 'unauthorized');
  } finally {
    server.close();
  }
});

test('an access token issued before a revocation is refused', async () => {
  const { server, base } = await bootApp(makeDb(userRows({ ...CLIENT, token_version: 3 })));
  try {
    const stale = await call(base, '/api/v1/auth/me', { token: token({ sub: CLIENT.id, tv: 0 }) });
    assert.equal(stale.status, 401);
    assert.match(stale.json.error.message, /session was ended/i);

    const current = await call(base, '/api/v1/auth/me', { token: token({ sub: CLIENT.id, tv: 3 }) });
    assert.equal(current.status, 200);
  } finally {
    server.close();
  }
});

test('a client token is refused on the admin surface (BFLA)', async () => {
  const { server, base } = await bootApp(makeDb(userRows(CLIENT)));
  try {
    const res = await call(base, '/api/v1/admin/stats', { token: token({ sub: CLIENT.id, role: 'client' }) });
    assert.equal(res.status, 403);
    assert.equal(res.json.error.code, 'role_forbidden');
  } finally {
    server.close();
  }
});

test('a coach who is not approved is refused on coach actions', async () => {
  const coach = { ...CLIENT, role: 'coach', coach_status: 'pending' };
  const { server, base } = await bootApp(makeDb(userRows(coach)));
  try {
    const res = await call(base, '/api/v1/coach/clients', { token: token({ sub: coach.id, role: 'coach' }) });
    assert.equal(res.status, 403);
    assert.equal(res.json.error.code, 'coach_not_approved');
  } finally {
    server.close();
  }
});

test('a locked account is refused before the password is even checked', async () => {
  resetRateLimits();
  const lockedUntil = new Date(Date.now() + 10 * 60_000).toISOString();
  const db = makeDb([
    { match: 'from api.users where lower(email)', rows: [{ id: CLIENT.id, email: CLIENT.email, role: 'client', password_hash: 'x', email_verified_at: null, status: 'active', failed_login_count: 0, locked_until: lockedUntil }] },
  ]);
  const { server, base } = await bootApp(db);
  try {
    const res = await call(base, '/api/v1/auth/login', { method: 'POST', body: { email: CLIENT.email, password: 'anything' } });
    assert.equal(res.status, 423);
    assert.equal(res.json.error.code, 'account_locked');
  } finally {
    server.close();
  }
});

test('the fifth wrong password locks the account', async () => {
  resetRateLimits();
  const hash = bcrypt.hashSync('right-password', 10);
  const db = makeDb([
    { match: 'from api.users where lower(email)', rows: [{ id: CLIENT.id, email: CLIENT.email, role: 'client', password_hash: hash, email_verified_at: null, status: 'active', failed_login_count: 4, locked_until: null }] },
  ]);
  const { server, base } = await bootApp(db);
  try {
    const res = await call(base, '/api/v1/auth/login', { method: 'POST', body: { email: CLIENT.email, password: 'wrong' } });
    assert.equal(res.status, 401);
    const lockWrite = db.calls.find((c) => c.text.includes('locked_until = now()'));
    assert.ok(lockWrite, 'the account lock was written');
  } finally {
    server.close();
  }
});

test('a correct password clears the failure counter', async () => {
  resetRateLimits();
  const hash = bcrypt.hashSync('right-password', 10);
  const db = makeDb([
    { match: 'from api.users where lower(email)', rows: [{ id: CLIENT.id, email: CLIENT.email, role: 'client', password_hash: hash, email_verified_at: null, status: 'active', failed_login_count: 2, locked_until: null }] },
    { match: 'insert into api.refresh_tokens', rows: [] },
    ...userRows(CLIENT),
  ]);
  const { server, base } = await bootApp(db);
  try {
    const res = await call(base, '/api/v1/auth/login', { method: 'POST', body: { email: CLIENT.email, password: 'right-password' } });
    assert.equal(res.status, 200);
    assert.ok(db.calls.some((c) => c.text.includes('failed_login_count = 0')), 'the counter is reset');
  } finally {
    server.close();
  }
});

test('reset codes are capped, then the reset is burned', async () => {
  resetRateLimits();
  const db = makeDb([
    { match: 'from api.users where lower(email)', rows: [{ id: CLIENT.id }] },
    { match: 'from api.password_resets', rows: [{ id: '33333333-3333-3333-3333-333333333333', user_id: CLIENT.id, code_hash: 'not-the-code', attempts: 7, expires_at: new Date(Date.now() + 600000).toISOString(), consumed_at: null }] },
  ]);
  const { server, base } = await bootApp(db);
  try {
    const res = await call(base, '/api/v1/auth/reset-password', {
      method: 'POST',
      body: { email: CLIENT.email, code: '123456', password: 'a-new-password' },
    });
    assert.equal(res.status, 429);
    assert.equal(res.json.error.code, 'too_many_attempts');
    assert.ok(db.calls.some((c) => c.text.includes('consumed_at = now()')), 'the reset is burned');
  } finally {
    server.close();
  }
});

test('signing up with an address that already has an account is a conflict, not a crash', async () => {
  resetRateLimits();
  const db = makeDb([
    { match: 'from api.users where lower(email)', rows: [{ id: CLIENT.id, email_verified_at: null, status: 'active' }] },
  ]);
  const { server, base } = await bootApp(db);
  try {
    const res = await call(base, '/api/v1/auth/register', {
      method: 'POST',
      body: { email: CLIENT.email, password: 'a-password' },
    });
    assert.equal(res.status, 409);
    assert.equal(res.json.error.code, 'email_already_registered');
  } finally {
    server.close();
  }
});

test('an upload whose bytes are not the type it claims is refused', async () => {
  resetRateLimits();
  const { server, base } = await bootApp(makeDb(userRows(CLIENT)));
  try {
    const form = new FormData();
    form.append('file', new Blob(['<html><script>alert(1)</script></html>'], { type: 'image/png' }), 'x.png');
    const res = await fetch(base + '/api/v1/uploads', {
      method: 'POST',
      headers: { Authorization: `Bearer ${token({ sub: CLIENT.id })}` },
      body: form,
    });
    assert.equal(res.status, 400);
    const body = await res.json();
    assert.equal(body.error.code, 'bad_request');
  } finally {
    server.close();
  }
});

test('the sniffer accepts the real formats and rejects a mislabelled one', () => {
  const png = Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a, 0, 0, 0, 0]);
  const jpeg = Buffer.from([0xff, 0xd8, 0xff, 0xe0, 0, 0, 0, 0]);
  const pdf = Buffer.from('%PDF-1.7\n');
  const html = Buffer.from('<html><body>hi</body></html>');

  assert.equal(sniffMatches('image/png', png), true);
  assert.equal(sniffMatches('image/jpeg', jpeg), true);
  assert.equal(sniffMatches('application/pdf', pdf), true);
  assert.equal(sniffMatches('image/png', html), false);
  assert.equal(sniffMatches('image/jpeg', png), false);
});

test('a voice note from a phone is audio, whatever brand the recorder wrote', () => {
  // The 32 bytes that decide it: size, 'ftyp', the major brand, then the
  // compatible brands. Android's MPEG4Writer writes 'isom' for AAC in an MP4,
  // iOS writes 'M4A ', and a clip's list carries 'avc1'.
  const isoBmff = (...brands) => {
    const head = Buffer.alloc(8);
    head.writeUInt32BE(28, 0);
    head.write('ftyp', 4, 'latin1');
    return Buffer.concat([head, Buffer.from(brands.join(''), 'latin1'), Buffer.alloc(16)]);
  };
  const androidNote = isoBmff('isom', '\u0000\u0000\u0002\u0000', 'isomiso2mp41');
  const iphoneNote = isoBmff('M4A ', '\u0000\u0000\u0002\u0000', 'M4A isomiso2');
  const clip = isoBmff('isom', '\u0000\u0000\u0002\u0000', 'isomiso2avc1mp41');

  assert.equal(sniffMatches('audio/mp4', androidNote), true, 'Android AAC in an MP4');
  assert.equal(sniffMatches('audio/mp4', iphoneNote), true, 'iOS AAC in an M4A');
  assert.equal(sniffMatches('audio/mp4', clip), false, 'a clip is not a voice note');
  assert.equal(sniffMatches('video/mp4', clip), true);

  // The bytes of an Android note cannot tell it from a clip, so the name does.
  assert.equal(detectMime(androidNote, 'note.m4a'), 'audio/mp4');
  assert.equal(detectMime(androidNote, 'clip.mp4'), 'video/mp4');
  assert.equal(detectMime(androidNote), 'video/mp4', 'no name, no claim: the brand decides');
});

test('an anonymous write never touches the idempotency store', async () => {
  const { idempotent } = await import('../dist/util.js');
  const seen = [];
  const dbPath = new URL('../dist/db.js', import.meta.url);
  const { createRequire } = await import('node:module');
  const require = createRequire(import.meta.url);
  const path = require.resolve('../dist/db.js');
  const previous = require.cache[path];
  require.cache[path] = {
    id: path,
    filename: path,
    loaded: true,
    exports: {
      one: async (text, params) => { seen.push({ text, params }); return null; },
      q: async () => [],
    },
  };
  try {
    // Anonymous callers have no account to scope a stored response to, and a
    // registration answer carries a token pair: sharing a key would share a
    // session. So the store is not read and not written at all.
    const result = await idempotent({ key: 'abc', route: 'POST /api/auth/register', userId: null, run: async () => ({ ok: true }) });
    assert.deepEqual(result, { ok: true });
    assert.equal(seen.length, 0, 'no lookup and no insert for an anonymous caller');

    // A signed-in caller keeps the scoped behaviour: the lookup carries the
    // account, so one account's key can never answer another's request.
    const userId = '11111111-1111-1111-1111-111111111111';
    await idempotent({ key: 'abc', route: 'POST /api/coach/application', userId, run: async () => ({ ok: true }) });
    assert.ok(seen[0].text.includes('user_id is not distinct from'), 'the lookup is scoped by account');
    assert.deepEqual(seen[0].params, ['abc', 'POST /api/coach/application', userId]);
  } finally {
    if (previous) require.cache[path] = previous; else delete require.cache[path];
    void dbPath;
  }
});

test('another coach\'s private meal is not readable by id (BOLA)', async () => {
  const otherCoach = '44444444-4444-4444-4444-444444444444';
  const mealId = '55555555-5555-5555-5555-555555555555';
  const db = makeDb([
    ...userRows(CLIENT),
    { match: 'from api.meals where id = $1', rows: [{ id: mealId, coach_id: otherCoach, is_public: false, name: 'Private' }] },
    { match: 'from api.subscriptions', rows: [] },
  ]);
  const { server, base } = await bootApp(db);
  try {
    const res = await call(base, `/api/v1/catalogue/meals/${mealId}`, { token: token({ sub: CLIENT.id }) });
    assert.equal(res.status, 404);
  } finally {
    server.close();
  }
});

test('a public meal is readable by anyone signed in', async () => {
  const mealId = '66666666-6666-6666-6666-666666666666';
  const db = makeDb([
    ...userRows(CLIENT),
    { match: 'from api.meals where id = $1', rows: [{ id: mealId, coach_id: null, is_public: true, name: 'Oats' }] },
  ]);
  const { server, base } = await bootApp(db);
  try {
    const res = await call(base, `/api/v1/catalogue/meals/${mealId}`, { token: token({ sub: CLIENT.id }) });
    assert.equal(res.status, 200);
    assert.equal(res.json.data.meal.name, 'Oats');
  } finally {
    server.close();
  }
});

test('an account with no password hash refuses a password login instead of crashing', async () => {
  resetRateLimits();
  const db = makeDb([
    { match: 'from api.users where lower(email)', rows: [{ id: CLIENT.id, email: CLIENT.email, role: 'client', password_hash: null, email_verified_at: null, status: 'active', failed_login_count: 0, locked_until: null }] },
  ]);
  const { server, base } = await bootApp(db);
  try {
    const res = await call(base, '/api/v1/auth/login', { method: 'POST', body: { email: CLIENT.email, password: 'anything' } });
    assert.equal(res.status, 401);
  } finally {
    server.close();
  }
});

test('a subscription whose paid period ended stops granting coach access', async () => {
  const { myCoachId } = await import('../dist/domain.js');
  const db = makeDb([]);
  const coach = await myCoachId(CLIENT.id);
  assert.equal(coach, null);
  const lookup = db.calls.find((c) => c.text.includes('from api.subscriptions'));
  assert.ok(lookup, 'the entitlement lookup ran');
  assert.ok(lookup.text.includes('current_period_end > now()'), 'expiry is part of the entitlement check');
});

test('the rate limiter keys on the socket address, not on X-Forwarded-For', async () => {
  const { clientIp } = await import('../dist/ratelimit.js');
  assert.equal(clientIp({ ip: '10.0.0.7', headers: { 'x-forwarded-for': '9.9.9.9' } }), '10.0.0.7');
  assert.equal(clientIp({ ip: '::ffff:10.0.0.7', headers: {} }), '10.0.0.7');
  assert.equal(clientIp({ headers: { 'x-forwarded-for': '9.9.9.9' } }), 'unknown');
});
