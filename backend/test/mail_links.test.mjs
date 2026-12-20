// Neither mail may carry a link.
//
// The reset mail stopped carrying one first, and the confirmation mail kept a
// "Confirm and continue" button plus an "Or paste this link in a browser" line
// until he asked for both to go: the code is typed in the app, so nothing in
// either message is clickable and nothing points at the site.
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

test('the reset email carries the code and no link to a browser page', async () => {
  const db = makeDb([
    { match: 'from api.users where lower(email) = $1', rows: [{ id: 'u-1', email: 'reset@example.com', full_name: 'Reset Test' }] },
    { match: 'insert into api.password_resets', rows: [] },
  ]);
  const { server, base } = await bootApp(db);
  try {
    mailer.clearMailOutbox();
    const sent = await call(base, '/api/v1/auth/forgot-password', {
      method: 'POST',
      body: { email: 'reset@example.com' },
    });
    assert.equal(sent.status, 200, sent.text);

    const outbox = mailer.mailOutbox();
    assert.equal(outbox.length, 1, 'exactly one message was handed to the transport');
    const mail = outbox[0];
    // The new password is chosen in the app. A link would send him to a browser
    // page instead, which is the thing this flow is not.
    assert.doesNotMatch(mail.text, /https?:\/\//, 'the text part carries no link');
    // The footer names the API host as text; what must not be there is a link.
    assert.doesNotMatch(mail.html, /<a\s|href=/i, 'the html carries no link');
    assert.doesNotMatch(mail.html, /reset-password/, 'no browser page is offered');
    assert.doesNotMatch(mail.text, /reset-password/, 'no route is named in the mail');

    // No image, no attachment, no inline part: the message is text and the code.
    assert.equal(mail.inline, undefined, 'nothing rides inside the message');
    assert.doesNotMatch(mail.html, /<img[^>]+src="cid:/i, 'no inline image is referenced');

    const code = mail.text.match(/Your code: (\d{6})/);
    assert.ok(code, 'the text part carries the code');
    assert.ok(mail.html.includes(code[1]), 'the html carries the same code');
    // The message is the mark and the digits: no instruction line either.
    assert.doesNotMatch(mail.html, /forgot password screen|Enter it/i, 'no instruction line');
    assert.doesNotMatch(mail.text, /forgot password screen|Enter it/i, 'no instruction line');
    assert.doesNotMatch(mail.text, /[\u0600-\u06FF]/, 'no second language block');
  } finally {
    server.close();
  }
});

test('the confirmation email carries the code and nothing clickable', async () => {
  const db = makeDb([
    { match: 'from api.users where lower(email) = $1 and deleted_at is null', rows: [] },
    { match: 'insert into api.pending_registrations', rows: [] },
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
    assert.doesNotMatch(registered.json.data.message, /link/i, 'the answer does not promise a link');

    const outbox = mailer.mailOutbox();
    assert.equal(outbox.length, 1, 'exactly one message was handed to the transport');
    const mail = outbox[0];

    // No button, no address to paste, no site address in the footer.
    assert.doesNotMatch(mail.html, /<a\s|href=/i, 'the html carries no link');
    assert.doesNotMatch(mail.text, /https?:\/\//, 'the text part carries no link');
    assert.doesNotMatch(mail.html, /paste this link/i, 'no paste-the-link line');
    assert.doesNotMatch(mail.html, /fitclub\.test/, 'no site address in the footer');
    assert.doesNotMatch(mail.text, /fitclub\.test/, 'no site address in the text');
    assert.doesNotMatch(mail.html, /<img[^>]+src="cid:/i, 'nothing rides inside the message');

    // The code stands on its own line, in both languages, and is the same code.
    const own = mail.text.split('\n').map((l) => l.trim()).filter((l) => /^\d{6}$/.test(l));
    assert.equal(own.length, 2, 'the code is on its own line in each language block');
    assert.ok(mail.html.includes(own[0]), 'the html carries the same code');
  } finally {
    server.close();
  }
});
