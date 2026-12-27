// The console's session, now a cookie the page cannot read.
//
// Each block is one property that has to hold for the cookie to be worth
// having: it is not reachable from script, it is not sent by another site, it
// carries a session on its own, a stale one cannot lock him out of signing in,
// and signing out takes it away and revokes what it stood for.
import test from 'node:test';
import assert from 'node:assert/strict';
import bcrypt from 'bcryptjs';
import { bootApp, call, makeDb, token, JWT_SECRET } from './helpers.mjs';
import { resetRateLimits } from '../dist/ratelimit.js';

process.env.JWT_SECRET = JWT_SECRET;
process.env.NODE_ENV = 'test';
process.env.CORS_ORIGINS = 'https://console.example';

const PASSWORD = 'right-password';
const ADMIN = {
  id: '22222222-2222-2222-2222-222222222222',
  email: 'admin@example.com',
  role: 'admin',
  status: 'active',
  full_name: 'A',
  coach_status: null,
  token_version: 0,
};

function userRows(user = ADMIN) {
  return [{ match: 'from api.users u', rows: [user] }];
}

/** A database that lets the admin sign in with PASSWORD. */
function loginDb(user = ADMIN) {
  return makeDb([
    {
      match: 'from api.users where lower(email)',
      rows: [
        {
          id: user.id,
          email: user.email,
          role: user.role,
          password_hash: bcrypt.hashSync(PASSWORD, 10),
          email_verified_at: null,
          status: 'active',
          failed_login_count: 0,
          locked_until: null,
        },
      ],
    },
    { match: 'insert into api.refresh_tokens', rows: [] },
    ...userRows(user),
  ]);
}

function signIn(base, headers = {}) {
  return call(base, '/api/v1/auth/login', {
    method: 'POST',
    headers,
    body: { email: ADMIN.email, password: PASSWORD },
  });
}

function cookieNamed(headers, name) {
  return (headers.getSetCookie?.() ?? []).find((line) => line.startsWith(`${name}=`)) ?? null;
}

test('signing in sets the session as cookies the page cannot read', async () => {
  resetRateLimits();
  const { server, base } = await bootApp(loginDb());
  try {
    const res = await signIn(base);
    assert.equal(res.status, 200);

    const access = cookieNamed(res.headers, 'fitclub_at');
    const refresh = cookieNamed(res.headers, 'fitclub_rt');
    assert.ok(access, 'the access cookie is set');
    assert.ok(refresh, 'the refresh cookie is set');
    for (const line of [access, refresh]) {
      assert.match(line, /HttpOnly/, 'script on the page cannot read it');
      assert.match(line, /SameSite=Lax/, 'another site cannot make the browser send it');
    }
    assert.match(refresh, /Path=\/api\/v1\/auth/, 'the refresh cookie only goes to the auth routes');

    // The apps keep using the Bearer header, so the body still carries the pair.
    assert.ok(res.json.data.access_token, 'the apps still get a token to send');
    assert.ok(res.json.data.refresh_token, 'and the refresh token they rotate with');
  } finally {
    server.close();
  }
});

test('the cookie alone is a session for a read', async () => {
  const db = makeDb([
    { match: 'from api.users where id = $1', rows: [{ ...ADMIN, phone: null, avatar_url: null, email_verified_at: null, created_at: null }] },
    ...userRows(),
  ]);
  const { server, base } = await bootApp(db);
  try {
    const res = await call(base, '/api/v1/auth/me', {
      headers: { Cookie: `fitclub_at=${token({ sub: ADMIN.id })}` },
    });
    assert.equal(res.status, 200);
    assert.equal(res.json.data.user.id, ADMIN.id);
  } finally {
    server.close();
  }
});

test('a cookie write from an origin the API does not know is refused', async () => {
  const { server, base } = await bootApp(makeDb(userRows()));
  try {
    const cookie = `fitclub_at=${token({ sub: ADMIN.id })}`;
    const stranger = await call(base, '/api/v1/auth/logout', {
      method: 'POST',
      headers: { Cookie: cookie, Origin: 'https://evil.example' },
      body: {},
    });
    assert.equal(stranger.status, 403);
    assert.equal(stranger.json.error.code, 'csrf_origin');

    const console_ = await call(base, '/api/v1/auth/logout', {
      method: 'POST',
      headers: { Cookie: cookie, Origin: 'https://console.example' },
      body: {},
    });
    assert.equal(console_.status, 200, 'the console itself may write');
  } finally {
    server.close();
  }
});

test('signing out revokes the refresh token and clears both cookies', async () => {
  const db = makeDb([{ match: 'update api.refresh_tokens', rows: [] }, ...userRows()]);
  const { server, base } = await bootApp(db);
  try {
    const res = await call(base, '/api/v1/auth/logout', {
      method: 'POST',
      headers: {
        Cookie: `fitclub_at=${token({ sub: ADMIN.id })}; fitclub_rt=refresh-token-value`,
        Origin: 'https://console.example',
      },
      body: {},
    });
    assert.equal(res.status, 200);
    assert.equal(res.json.data.status, 'logged_out');

    const access = cookieNamed(res.headers, 'fitclub_at');
    const refresh = cookieNamed(res.headers, 'fitclub_rt');
    assert.match(access, /Max-Age=0/, 'the access cookie is expired');
    assert.match(refresh, /Max-Age=0/, 'the refresh cookie is expired');
    assert.ok(
      db.calls.some((c) => c.text.includes('update api.refresh_tokens set revoked_at')),
      'the refresh token is revoked server-side, not just forgotten by the browser',
    );
  } finally {
    server.close();
  }
});

test('a stale session cookie does not stop him signing in again', async () => {
  resetRateLimits();
  const { server, base } = await bootApp(loginDb());
  try {
    // Three ways a cookie can be stale: signed with another secret, issued
    // before a revocation, or left behind by an account that was suspended.
    const stale = [
      `fitclub_at=${token({ sub: ADMIN.id }, 'dev-only-secret-change-me')}`,
      `fitclub_at=${token({ sub: ADMIN.id, tv: 9 })}`,
      'fitclub_at=not-a-token-at-all',
    ];
    for (const cookie of stale) {
      const res = await signIn(base, { Cookie: cookie });
      assert.equal(res.status, 200, `sign-in still works with ${cookie.slice(0, 24)}…`);
      assert.ok(cookieNamed(res.headers, 'fitclub_at'), 'and replaces the stale cookie');
    }
  } finally {
    server.close();
  }
});
