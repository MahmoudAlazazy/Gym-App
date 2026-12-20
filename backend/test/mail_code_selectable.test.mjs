// The six digits have to be copyable with a thumb.
//
// A code that arrives as an image, inside a link, or broken up by markup cannot
// be selected on a phone, and the person is left retyping it. These assertions
// hold the templates to plain selectable text in a monospace face, on its own
// line, in both the HTML and the plain-text alternative.
import test from 'node:test';
import assert from 'node:assert/strict';

process.env.NODE_ENV = 'test';
process.env.MAIL_FROM = 'FIT CLUB <no-reply@fitclub.test>';
process.env.PUBLIC_BASE_URL = 'https://api.fitclub.test';

const { passwordResetEmail, verificationEmail } = await import('../dist/mailer.js');

const CODE = '540053';
const LINK = 'https://api.fitclub.test/api/v1/auth/reset-password/confirm?token=abc';

/** The piece of HTML that holds the code, with its attributes. */
function codeElement(html) {
  const match = html.match(/<div[^>]*>\s*540053\s*<\/div>/);
  assert.ok(match, 'the code is a plain text node in its own element');
  return match[0];
}

test('the reset mail carries the code as selectable monospace text', () => {
  const mail = passwordResetEmail({ name: 'Test', code: CODE, minutes: 60 });

  const element = codeElement(mail.html);
  assert.match(element, /monospace/, 'the code is set in a monospace face');
  assert.match(element, /user-select:\s*text/, 'the code cannot be switched to unselectable');
  assert.match(element, /font-size:\s*3\dpx/, 'the code is large enough to read and tap');

  // Nothing may take the digits away from a selection.
  assert.doesNotMatch(mail.html, /<a[^>]*>[^<]*540053/, 'the code is not inside a link');
  assert.doesNotMatch(mail.html, /<img[^>]*540053/, 'the code is not an image');
  assert.doesNotMatch(mail.html, /\d\s*<[^>]+>\s*\d/, 'no tag sits between the digits');
  assert.doesNotMatch(mail.html, /user-select:\s*none/, 'nothing on the page blocks selection');

  // The plain-text alternative puts the code alone on its own line.
  const lines = mail.text.split('\n').map((line) => line.trim());
  assert.ok(lines.includes(CODE), 'the code is a line by itself in the text part');
  assert.ok(
    lines.some((line) => /password reset code:?$/i.test(line)),
    'the text part labels the code',
  );

  // A long press copies the six digits and nothing else.
  const selected = mail.html.match(/<div[^>]*>\s*(\d{6})\s*<\/div>/);
  assert.equal(selected[1], CODE);
});

test('the confirmation mail carries the code the same way', () => {
  const mail = verificationEmail({ name: 'Test', code: CODE, link: LINK, minutes: 60, role: 'client' });

  const element = codeElement(mail.html);
  assert.match(element, /monospace/);
  assert.match(element, /user-select:\s*text/);
  assert.doesNotMatch(mail.html, /<a[^>]*>[^<]*540053/, 'the code is not inside a link');

  const lines = mail.text.split('\n').map((line) => line.trim());
  assert.ok(lines.includes(CODE), 'the code is a line by itself in the text part');
});
