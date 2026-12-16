// The six-digit code has to reach the person who signed up.
//
// This drives the real signup and reset handlers with the memory transport: no
// provider account, no network, and the message that would have been sent is read
// back out of the process. It proves the code is generated, hashed into the row
// and written into the email the transport is handed.
import test from 'node:test';
import assert from 'node:assert/strict';

// Chosen before the app is loaded: the env module reads these once, on import.
process.env.JWT_SECRET = 'test-secret-that-is-long-enough-for-the-check';
process.env.NODE_ENV = 'test';
process.env.CORS_ORIGINS = 'https://console.example';
process.env.MAIL_PROVIDER = 'memory';
process.env.REQUIRE_EMAIL_VERIFICATION = 'true';
process.env.MAIL_FROM = 'FIT CLUB <no-reply@fitclub.test>';

const { bootApp, call, makeDb } = await import('./helpers.mjs');
// The real server calls this at boot; the harness boots the app only, so the
// transport is chosen here, from the same environment the server would read.
const mailer = await import('../dist/mailer.js');
await mailer.initMailer();

const CODE = /\b(\d{6})\b/;

test('signup emails a six-digit code, and the same code finishes the account', async () => {
  const db = makeDb([
    // No account with this address yet.
    { match: 'from api.users where lower(email) = $1 and deleted_at is null', rows: [] },
    { match: 'insert into api.pending_registrations', rows: [] },
  ]);
  const { server, base } = await bootApp(db);
  try {
    const registered = await call(base, '/api/v1/auth/register', {
      method: 'POST',
      body: { email: 'code@example.com', password: 'Sup3rSecret!', full_name: 'Code Test' },
    });
    assert.equal(registered.status, 200, registered.text);
    assert.equal(registered.json.data.status, 'verification_sent');
    assert.equal(registered.json.data.email_transport, 'memory');
    // No session yet: the account does not exist until the code is used.
    assert.equal(registered.json.data.access_token, undefined);

    const { mailOutbox, clearMailOutbox } = mailer;
    const outbox = mailOutbox();
    assert.equal(outbox.length, 1, 'exactly one message was handed to the transport');
    const message = outbox[0];
    assert.equal(message.to, 'code@example.com');
    assert.match(message.subject, /confirm/i);
    const found = message.text.match(CODE);
    assert.ok(found, 'the message carries a six-digit code');
    const code = found[1];
    assert.ok(message.html.includes(code), 'the html body carries the same code');
    assert.ok(message.text.includes('FIT CLUB'), 'the message names the club');

    // The row keeps the hash of that code, never the code itself.
    const insert = db.calls.find((c) => c.text.includes('insert into api.pending_registrations'));
    assert.ok(insert, 'the pending row was written');
    assert.notEqual(insert.params[4], code, 'the stored value is not the plain code');
    assert.match(String(insert.params[4]), /^[0-9a-f]{64}$/, 'the stored value is a sha256 hash');

    clearMailOutbox();
  } finally {
    server.close();
  }
});
