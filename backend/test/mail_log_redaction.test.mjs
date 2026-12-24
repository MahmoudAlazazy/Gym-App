// A code that reaches a log line is a code someone else can use.
//
// With no provider configured the mailer prints the message instead of sending
// it, and that message carries the six-digit code. The transport therefore has
// to mask it: this drives sendMail in log mode and reads what actually reached
// stdout, so a regression that starts printing the code again fails here.
import test from 'node:test';
import assert from 'node:assert/strict';

process.env.JWT_SECRET = 'test-secret-that-is-long-enough-for-the-check';
process.env.NODE_ENV = 'test';
process.env.MAIL_PROVIDER = 'log';
delete process.env.SMTP_HOST;
delete process.env.BREVO_API_KEY;
delete process.env.MAILJET_API_KEY;
delete process.env.ELASTIC_EMAIL_API_KEY;

const mailer = await import('../dist/mailer.js');
await mailer.initMailer();

const CODE = '424242';

test('the log transport masks the code it prints', async () => {
  const lines = [];
  const originalLog = console.log;
  console.log = (...args) => {
    lines.push(args.map(String).join(' '));
  };
  let result;
  try {
    result = await mailer.sendMail({
      to: 'log@example.com',
      subject: 'FIT CLUB: confirm your email',
      text: `Your code:\n\n${CODE}\n\nExpires in 10 minutes.`,
      html: `<div>${CODE}</div>`,
      secrets: [CODE],
    });
  } finally {
    console.log = originalLog;
  }
  assert.equal(result.transport, 'log');
  const printed = lines.join('\n');
  assert.ok(printed.includes('log@example.com'), 'the recipient is still logged');
  assert.ok(!printed.includes(CODE), 'the code is not in the log');
  assert.ok(printed.includes('[code hidden]'), 'the code is masked, not silently dropped');
});

test('a message with no declared secret prints as it always did', async () => {
  const lines = [];
  const originalLog = console.log;
  console.log = (...args) => {
    lines.push(args.map(String).join(' '));
  };
  try {
    await mailer.sendMail({
      to: 'plain@example.com',
      subject: 'FIT CLUB: coach application approved',
      text: 'Your application was approved.',
      html: '<p>Your application was approved.</p>',
    });
  } finally {
    console.log = originalLog;
  }
  const printed = lines.join('\n');
  assert.ok(printed.includes('Your application was approved.'), 'nothing is masked without a secret');
});

test('neither code email carries the code in its subject line', () => {
  // Provider dashboards and mail previews list subjects, so a code there is a
  // code readable without the inbox.
  const verify = mailer.verificationEmail({ name: 'Test', code: CODE, minutes: 10, role: 'client' });
  const reset = mailer.passwordResetEmail({ name: 'Test', code: CODE, minutes: 10 });
  assert.ok(!verify.subject.includes(CODE), 'the confirmation subject is clean');
  assert.ok(!reset.subject.includes(CODE), 'the reset subject is clean');
  assert.deepEqual(verify.secrets, [CODE], 'the confirmation email declares its code');
  assert.deepEqual(reset.secrets, [CODE], 'the reset email declares its code');
  assert.ok(verify.text.includes(CODE), 'the code still reaches the person by email');
  assert.ok(reset.text.includes(CODE), 'the reset code still reaches the person by email');
});
