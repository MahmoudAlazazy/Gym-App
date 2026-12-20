// The link in the email has to open the page the server actually serves.
//
// Both mail templates used to build their link from the bare `/api/...` path
// while every route is mounted under the version prefix, so the reset link and
// the confirmation link answered 404 the moment a real person clicked them.
// This drives the real handlers with the memory transport, takes the link out of
// the message that would have been sent, and opens it.
import test from 'node:test';
import assert from 'node:assert/strict';

// Chosen before the app is loaded: the env module reads these once, on import.
process.env.JWT_SECRET = 'test-secret-that-is-long-enough-for-the-check';
process.env.NODE_ENV = 'test';
process.env.CORS_ORIGINS = 'https://console.example';
process.env.MAIL_PROVIDER = 'memory';
process.env.REQUIRE_EMAIL_VERIFICATION = 'true';
process.env.MAIL_FROM = 'FIT CLUB <no-reply@fitclub.test>';
process.env.PUBLIC_BASE_URL = 'https://api.fitclub.test';

const { bootApp, call, makeDb } = await import('./helpers.mjs');
const mailer = await import('../dist/mailer.js');
await mailer.initMailer();

const VERSIONED = /\/api\/v1\/auth\//;

/** The one link inside a message, as a path the test can open. */
function linkPath(text) {
  const found = text.match(/https:\/\/api\.fitclub\.test(\/api\/[^\s<"]+)/);
  assert.ok(found, 'the message carries a link to the API');
  return found[1];
}

test('the reset email links to the versioned page, and that page opens', async () => {
  const db = makeDb([
    { match: 'from api.users where lower(email) = $1', rows: [{ id: 'u-1', email: 'reset@example.com', full_name: 'Reset Test' }] },
    { match: 'insert into api.password_resets', rows: [] },
    // The confirm page looks the token up before it renders the form.
    {
      match: 'from api.password_resets where token_hash = $1',
      rows: [{ id: 'r-1', expires_at: new Date(Date.now() + 600_000).toISOString(), consumed_at: null }],
    },
  ]);
  const { server, base } = await bootApp(db);
  try {
    mailer.clearMailOutbox();
    const sent = await call(base, '/api/v1/auth/forgot-password', {
      method: 'POST',
      body: { email: 'reset@example.com' },
    });
    assert.equal(sent.status, 200, sent.text);
    assert.equal(sent.json.data.status, 'reset_email_sent');

    const outbox = mailer.mailOutbox();
    assert.equal(outbox.length, 1, 'exactly one message was handed to the transport');
    const path = linkPath(outbox[0].text);
    assert.match(path, VERSIONED, `the link points at the served route, not ${path}`);
    assert.match(linkPath(outbox[0].html), VERSIONED, 'the html body carries the same link');

    const page = await call(base, path);
    assert.equal(page.status, 200, page.text);
    assert.match(page.text, /Choose a new password/, 'the link renders the reset form');
    // The form has to post to the versioned route too, or saving the password fails.
    assert.match(page.text, /"\/api\/v1\/auth\/reset-password"/, 'the form posts to the versioned route');
  } finally {
    server.close();
  }
});

test('the confirmation email links to the versioned page, and that page opens', async () => {
  const db = makeDb([
    { match: 'from api.users where lower(email) = $1 and deleted_at is null', rows: [] },
    { match: 'insert into api.pending_registrations', rows: [] },
    {
      match: 'from api.pending_registrations where token_hash = $1',
      rows: [
        {
          id: 'p-1',
          email: 'confirm@example.com',
          password_hash: 'hash',
          full_name: 'Confirm Test',
          role: 'client',
          phone: null,
          expires_at: new Date(Date.now() + 600_000).toISOString(),
        },
      ],
    },
    { match: 'insert into api.users', rows: [{ id: 'u-2', email: 'confirm@example.com', role: 'client', full_name: 'Confirm Test', status: 'active' }] },
    { match: 'delete from api.pending_registrations', rows: [] },
  ]);
  const { server, base } = await bootApp(db);
  try {
    mailer.clearMailOutbox();
    const registered = await call(base, '/api/v1/auth/register', {
      method: 'POST',
      body: { email: 'confirm@example.com', password: 'Sup3rSecret!', full_name: 'Confirm Test' },
    });
    assert.equal(registered.status, 200, registered.text);
    assert.equal(registered.json.data.status, 'verification_sent');

    const outbox = mailer.mailOutbox();
    assert.equal(outbox.length, 1, 'exactly one message was handed to the transport');
    const path = linkPath(outbox[0].text);
    assert.match(path, VERSIONED, `the link points at the served route, not ${path}`);

    const page = await call(base, path);
    assert.equal(page.status, 200, page.text);
    assert.match(page.text, /Email confirmed/, 'the link confirms the address');
  } finally {
    server.close();
  }
});
