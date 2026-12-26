// The second factor, against the vectors in the RFC.
//
// A TOTP that is wrong by one character is a lockout, and one that accepts a
// stale window is not a second factor at all. These are the published test
// vectors, not values produced by the same code under test.
import test from 'node:test';
import assert from 'node:assert/strict';
import { base32Decode, base32Encode, consumeRecoveryCode, generateRecoveryCodes, generateSecret, otpauthUri, totp, verifyTotp } from '../dist/mfa.js';

const SECRET = base32Encode(Buffer.from('12345678901234567890', 'ascii'));

test('the secret round-trips through base32', () => {
  assert.equal(base32Decode(SECRET).toString('ascii'), '12345678901234567890');
});

test('the code matches RFC 6238 at the published timestamps', () => {
  // RFC 6238 appendix B, SHA-1 rows (the 8-digit values, trimmed to 6).
  assert.equal(totp(SECRET, 59_000), '287082');
  assert.equal(totp(SECRET, 1_111_111_109_000), '081804');
  assert.equal(totp(SECRET, 1_111_111_111_000), '050471');
  assert.equal(totp(SECRET, 1_234_567_890_000), '005924');
});

test('a code is accepted one step either side, and refused further out', () => {
  const now = 1_700_000_000_000;
  const current = totp(SECRET, now);
  assert.equal(verifyTotp(SECRET, current, now), true);
  assert.equal(verifyTotp(SECRET, totp(SECRET, now - 30_000), now), true);
  assert.equal(verifyTotp(SECRET, totp(SECRET, now + 30_000), now), true);
  assert.equal(verifyTotp(SECRET, totp(SECRET, now - 120_000), now), false);
  assert.equal(verifyTotp(SECRET, '000000', now), false);
  assert.equal(verifyTotp(SECRET, '12345', now), false);
});

test('a secret is 32 base32 characters and a URI an app can read', () => {
  const secret = generateSecret();
  assert.equal(secret.length, 32);
  const uri = otpauthUri('admin@example.com', secret);
  assert.match(uri, /^otpauth:\/\/totp\//);
  assert.match(uri, /secret=[A-Z2-7]+/);
  assert.match(uri, /issuer=FIT\+CLUB/);
});

test('a recovery code works once and is then spent', () => {
  const { plain, hashes } = generateRecoveryCodes(3);
  assert.equal(plain.length, 3);
  const remaining = consumeRecoveryCode(hashes, plain[1]);
  assert.equal(remaining.length, 2);
  assert.equal(consumeRecoveryCode(remaining, plain[1]), null, 'the same code cannot be used twice');
  assert.equal(consumeRecoveryCode(remaining, plain[0]).length, 1);
  assert.equal(consumeRecoveryCode(null, plain[0]), null);
});
