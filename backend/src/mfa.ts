import crypto from 'crypto';

/**
 * Time-based one-time codes, without a dependency.
 *
 * The algorithm is RFC 6238 with the parameters every authenticator app assumes
 * (HMAC-SHA1, 30 second step, 6 digits). It is short enough to read, which
 * matters more here than saving the code: this is the second factor on the one
 * account that can approve money.
 */

const ALPHABET = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567';
const STEP_SECONDS = 30;
const DIGITS = 6;

export function base32Encode(buffer: Buffer): string {
  let bits = 0;
  let value = 0;
  let out = '';
  for (const byte of buffer) {
    value = (value << 8) | byte;
    bits += 8;
    while (bits >= 5) {
      out += ALPHABET[(value >>> (bits - 5)) & 31];
      bits -= 5;
    }
  }
  if (bits > 0) out += ALPHABET[(value << (5 - bits)) & 31];
  return out;
}

export function base32Decode(input: string): Buffer {
  const clean = input.toUpperCase().replace(/[^A-Z2-7]/g, '');
  let bits = 0;
  let value = 0;
  const out: number[] = [];
  for (const char of clean) {
    const index = ALPHABET.indexOf(char);
    if (index === -1) continue;
    value = (value << 5) | index;
    bits += 5;
    if (bits >= 8) {
      out.push((value >>> (bits - 8)) & 255);
      bits -= 8;
    }
  }
  return Buffer.from(out);
}

/** A fresh 160-bit secret, the size the RFC recommends. */
export function generateSecret(): string {
  return base32Encode(crypto.randomBytes(20));
}

export function totp(secret: string, atMs: number = Date.now()): string {
  const counter = Math.floor(atMs / 1000 / STEP_SECONDS);
  const buf = Buffer.alloc(8);
  buf.writeUInt32BE(Math.floor(counter / 2 ** 32), 0);
  buf.writeUInt32BE(counter % 2 ** 32, 4);
  const digest = crypto.createHmac('sha1', base32Decode(secret)).update(buf).digest();
  const offset = digest[digest.length - 1] & 0x0f;
  const code = ((digest[offset] & 0x7f) << 24) | (digest[offset + 1] << 16) | (digest[offset + 2] << 8) | digest[offset + 3];
  return String(code % 10 ** DIGITS).padStart(DIGITS, '0');
}

/**
 * A code is accepted in the step it belongs to and one step either side, which
 * is the tolerance every authenticator app assumes for clock drift.
 */
export function verifyTotp(secret: string, code: string, atMs: number = Date.now()): boolean {
  const clean = String(code || '').replace(/\D/g, '');
  if (clean.length !== DIGITS) return false;
  for (let drift = -1; drift <= 1; drift += 1) {
    const candidate = totp(secret, atMs + drift * STEP_SECONDS * 1000);
    if (crypto.timingSafeEqual(Buffer.from(candidate), Buffer.from(clean))) return true;
  }
  return false;
}

/** The URI an authenticator app reads from a QR code. */
export function otpauthUri(account: string, secret: string, issuer = 'FIT CLUB'): string {
  const label = encodeURIComponent(`${issuer}:${account}`);
  const params = new URLSearchParams({ secret, issuer, algorithm: 'SHA1', digits: String(DIGITS), period: String(STEP_SECONDS) });
  return `otpauth://totp/${label}?${params.toString()}`;
}

/** Hashes only: the plain codes are shown once, at enrolment, and never stored. */
export function hashRecoveryCode(code: string): string {
  return crypto.createHash('sha256').update(code.trim().toUpperCase()).digest('hex');
}

export function generateRecoveryCodes(count = 10): { plain: string[]; hashes: string[] } {
  const plain: string[] = [];
  for (let i = 0; i < count; i += 1) {
    // 10 characters from a 32-symbol alphabet: 50 bits each, single use.
    plain.push(base32Encode(crypto.randomBytes(7)).slice(0, 10));
  }
  return { plain, hashes: plain.map(hashRecoveryCode) };
}

/** Returns the hashes that remain, or null when the code was not one of them. */
export function consumeRecoveryCode(hashes: string[] | null, code: string): string[] | null {
  if (!hashes || hashes.length === 0) return null;
  const hash = hashRecoveryCode(code);
  const index = hashes.indexOf(hash);
  if (index === -1) return null;
  return [...hashes.slice(0, index), ...hashes.slice(index + 1)];
}
