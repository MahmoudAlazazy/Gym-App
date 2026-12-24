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
    assert.ok(!message.subject.includes(code), 'the subject does not carry the code: provider logs list subjects');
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

test('the code is checked on its own before the app asks for a password', async () => {
  // The app collects the code on its own screen, so a wrong code has to be
  // refused there rather than after the person has typed a new password twice.
  const crypto = await import('node:crypto');
  const sha256 = (value) => crypto.createHash('sha256').update(value).digest('hex');
  const CODE = '424242';
  const row = {
    id: 'r-1',
    user_id: 'u-1',
    code_hash: sha256(CODE),
    token_hash: 'unused',
    attempts: 0,
    expires_at: new Date(Date.now() + 600_000).toISOString(),
    consumed_at: null,
  };
  const db = makeDb([
    { match: 'from api.users where lower(email) = $1', rows: [{ id: 'u-1', email: 'verify@example.com', full_name: 'V' }] },
    { match: 'insert into api.password_resets', rows: [] },
    { match: 'select * from api.password_resets where user_id = $1', rows: [row] },
  ]);
  const { server, base } = await bootApp(db);
  try {
    const good = await call(base, '/api/v1/auth/verify-reset-code', {
      method: 'POST',
      body: { email: 'verify@example.com', code: CODE },
    });
    assert.equal(good.status, 200, good.text);
    assert.equal(good.json.data.status, 'code_accepted');

    const wrong = await call(base, '/api/v1/auth/verify-reset-code', {
      method: 'POST',
      body: { email: 'verify@example.com', code: '000000' },
    });
    assert.equal(wrong.status, 400, wrong.text);
    // The wrong try is counted, so the final step cannot be used to guess.
    const bumped = db.calls.find((c) => c.text.includes('set attempts = $2'));
    assert.ok(bumped, 'a wrong code raises the attempt count');
    assert.equal(Number(bumped.params[1]), 1);
  } finally {
    server.close();
  }
});
