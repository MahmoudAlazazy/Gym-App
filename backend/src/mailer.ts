import fs from 'node:fs';
import path from 'node:path';
import nodemailer, { Transporter } from 'nodemailer';
import { env } from './env';

type Mode = 'smtp' | 'brevo' | 'mailjet' | 'elasticemail' | 'ethereal' | 'memory' | 'log';

/** A message the memory transport kept instead of sending. */
/** One image that travels inside the message instead of being fetched. */
export interface InlineImage {
  filename: string;
  contentType: string;
  contentId: string;
  base64: string;
}

export interface CapturedMail {
  to: string;
  subject: string;
  text: string;
  html: string;
}

/// MAIL_PROVIDER=memory keeps every message in this list and sends nothing.
///
/// It exists so a test can drive the real signup and reset code paths and read
/// the message that would have gone out, including the six-digit code, without a
/// provider account and without a single byte leaving the machine.
const outbox: CapturedMail[] = [];
export function mailOutbox(): CapturedMail[] {
  return outbox;
}
export function clearMailOutbox(): void {
  outbox.length = 0;
}
let transporter: Transporter | null = null;
let mode: Mode = 'log';

export function mailMode(): Mode {
  return mode;
}

/** From address that SMTP will actually accept (Gmail rewrites anything else). */
export function fromAddress(): string {
  const user = env.smtpUser;
  if (user.includes('@gmail.com') && !env.mailFrom.includes(user)) {
    return `${env.appName} <${user}>`;
  }
  return env.mailFrom;
}

export async function initMailer(): Promise<void> {
  // Free hosts (Render included) block outbound SMTP ports 25, 465 and 587, so an HTTPS
  // provider is the only transport that works there. A provider wins over SMTP when both
  // are configured; MAIL_PROVIDER forces one when several keys are present.
  const allows = (name: string) => env.mailProvider === '' || env.mailProvider === name;
  // The memory transport is chosen explicitly, never by default: a missing key
  // must not quietly turn into "pretend it was sent".
  if (env.mailProvider === 'memory') {
    mode = 'memory';
    console.warn('[mail] MAIL_PROVIDER=memory: messages are kept in process, not sent');
    return;
  }
  if (allows('elasticemail') && env.elasticEmailApiKey) {
    mode = 'elasticemail';
    console.log('[mail] using the Elastic Email HTTPS API (no SMTP ports involved)');
    return;
  }
  if (allows('mailjet') && env.mailjetApiKey && env.mailjetApiSecret) {
    mode = 'mailjet';
    console.log('[mail] using the Mailjet HTTPS API (no SMTP ports involved)');
    return;
  }
  if (allows('brevo') && env.brevoApiKey) {
    mode = 'brevo';
    console.log('[mail] using the Brevo HTTPS API (no SMTP ports involved)');
    return;
  }
  if (env.mailProvider === 'log') {
    mode = 'log';
    console.warn('[mail] MAIL_PROVIDER=log: emails are logged, not sent');
    return;
  }
  if (env.smtpTransport === 'ethereal') {
    const acc = await nodemailer.createTestAccount();
    transporter = nodemailer.createTransport({
      host: acc.smtp.host,
      port: acc.smtp.port,
      secure: acc.smtp.secure,
      auth: { user: acc.user, pass: acc.pass },
    });
    mode = 'ethereal';
    console.log('[mail] using an Ethereal test inbox (no real delivery)');
    return;
  }
  if (env.smtpHost) {
    transporter = nodemailer.createTransport({
      host: env.smtpHost,
      port: env.smtpPort,
      secure: env.smtpSecure,
      requireTLS: !env.smtpSecure && env.smtpPort === 587,
      auth: env.smtpUser ? { user: env.smtpUser, pass: env.smtpPass } : undefined,
      connectionTimeout: 8_000,
      greetingTimeout: 8_000,
      socketTimeout: 15_000,
    });
    mode = 'smtp';
    try {
      await transporter.verify();
      console.log(`[mail] SMTP ready at ${env.smtpHost}:${env.smtpPort} as ${env.smtpUser || '(no auth)'}`);
    } catch (err: any) {
      console.error('[mail] SMTP verify failed:', err?.message || err);
    }
    return;
  }
  mode = 'log';
  console.warn('[mail] SMTP_HOST is not set: emails will be logged, not sent');
}

export interface SendResult {
  delivered: boolean;
  transport: Mode;
  message_id?: string;
  preview_url?: string;
  error?: string;
}

async function sendViaBrevo(opts: {
  to: string;
  subject: string;
  text: string;
  html: string;
  inline?: InlineImage[];
}): Promise<SendResult> {
  const from = fromAddress();
  const match = from.match(/^\s*(.*?)\s*<([^>]+)>\s*$/);
  const sender = match ? { name: match[1] || env.appName, email: match[2] } : { name: env.appName, email: from };
  try {
    const res = await fetch(env.brevoApiUrl, {
      method: 'POST',
      headers: {
        'api-key': env.brevoApiKey,
        'content-type': 'application/json',
        accept: 'application/json',
      },
      body: JSON.stringify({
        sender,
        to: [{ email: opts.to }],
        subject: opts.subject,
        htmlContent: opts.html,
        textContent: opts.text,
        // Brevo's field is `attachment`, and an inline image is matched by the
        // attachment's name, so the html points at cid:<filename>. A capital
        // `Attachment` is accepted without complaint and silently dropped, which
        // is how the mark went missing the first time.
        ...(opts.inline && opts.inline.length
          ? {
              attachment: opts.inline.map((image) => ({
                name: image.filename,
                content: image.base64,
              })),
            }
          : {}),
      }),
      signal: AbortSignal.timeout(10_000),
    });
    const body: any = await res.json().catch(() => ({}));
    if (!res.ok) {
      const message = body?.message || `HTTP ${res.status}`;
      console.error('[mail] brevo rejected the message:', message);
      return { delivered: false, transport: 'brevo', error: message };
    }
    return { delivered: true, transport: 'brevo', message_id: body?.messageId };
  } catch (err: any) {
    const message = err?.message || String(err);
    console.error('[mail] brevo send failed:', message);
    return { delivered: false, transport: 'brevo', error: message };
  }
}

async function sendViaMailjet(opts: {
  to: string;
  subject: string;
  text: string;
  html: string;
  inline?: InlineImage[];
}): Promise<SendResult> {
  const from = fromAddress();
  const match = from.match(/^\s*(.*?)\s*<([^>]+)>\s*$/);
  const sender = match
    ? { Email: match[2], Name: match[1] || env.appName }
    : { Email: from, Name: env.appName };
  const auth = Buffer.from(`${env.mailjetApiKey}:${env.mailjetApiSecret}`).toString('base64');
  try {
    const res = await fetch(env.mailjetApiUrl, {
      method: 'POST',
      headers: {
        authorization: `Basic ${auth}`,
        'content-type': 'application/json',
        accept: 'application/json',
      },
      body: JSON.stringify({
        Messages: [
          {
            From: sender,
            To: [{ Email: opts.to }],
            Subject: opts.subject,
            TextPart: opts.text,
            HTMLPart: opts.html,
          },
        ],
        SandboxMode: false,
      }),
      signal: AbortSignal.timeout(10_000),
    });
    const body: any = await res.json().catch(() => ({}));
    const first = body?.Messages?.[0];
    if (!res.ok || (first && first.Status === 'error')) {
      const message =
        first?.Errors?.map((e: any) => e.ErrorMessage).join('; ') ||
        body?.ErrorMessage ||
        `HTTP ${res.status}`;
      console.error('[mail] mailjet rejected the message:', message);
      return { delivered: false, transport: 'mailjet', error: message };
    }
    return {
      delivered: true,
      transport: 'mailjet',
      message_id: first?.To?.[0]?.MessageID || undefined,
    };
  } catch (err: any) {
    const message = err?.message || String(err);
    console.error('[mail] mailjet send failed:', message);
    return { delivered: false, transport: 'mailjet', error: message };
  }
}

async function sendViaElasticEmail(opts: {
  to: string;
  subject: string;
  text: string;
  html: string;
  inline?: InlineImage[];
}): Promise<SendResult> {
  try {
    const res = await fetch(env.elasticEmailApiUrl, {
      method: 'POST',
      headers: {
        'X-API-KEY': env.elasticEmailApiKey,
        'content-type': 'application/json',
        accept: 'application/json',
      },
      body: JSON.stringify({
        Recipients: [{ Email: opts.to }],
        Content: {
          From: fromAddress(),
          Subject: opts.subject,
          Body: [
            { ContentType: 'HTML', Content: opts.html, Charset: 'utf-8' },
            { ContentType: 'PlainText', Content: opts.text, Charset: 'utf-8' },
          ],
        },
      }),
      signal: AbortSignal.timeout(10_000),
    });
    const body: any = await res.json().catch(() => ({}));
    if (!res.ok) {
      const message = body?.Error || body?.error || `HTTP ${res.status}`;
      console.error('[mail] elastic email rejected the message:', message);
      return { delivered: false, transport: 'elasticemail', error: message };
    }
    return { delivered: true, transport: 'elasticemail', message_id: body?.MessageID || body?.TransactionID };
  } catch (err: any) {
    const message = err?.message || String(err);
    console.error('[mail] elastic email send failed:', message);
    return { delivered: false, transport: 'elasticemail', error: message };
  }
}

/**
 * The club's mark, as a small PNG that rides inside the message.
 *
 * A remote image is blocked until the person allows it, and a broken logo is
 * worse than none, so the file is attached and referenced by Content-ID. It is
 * read once and kept: every message carries the same bytes.
 */
const LOGO_CID = 'fitclub-logo.png';
let logoCache: InlineImage | null | undefined;

export function logoImage(): InlineImage | null {
  if (logoCache !== undefined) return logoCache;
  try {
    const file = path.join(process.cwd(), 'assets', 'fitclub-logo.png');
    logoCache = {
      filename: 'fitclub-logo.png',
      contentType: 'image/png',
      contentId: LOGO_CID,
      base64: fs.readFileSync(file).toString('base64'),
    };
  } catch {
    // No file in this build: the mail goes out without the mark rather than
    // with a broken image.
    logoCache = null;
  }
  return logoCache;
}

/** The Content-ID the HTML points at, when this transport can carry an image. */
export function inlineLogoId(): string | null {
  const carries = mode === 'brevo' || mode === 'smtp' || mode === 'ethereal' || mode === 'memory';
  return carries && logoImage() ? LOGO_CID : null;
}

export async function sendMail(opts: {
  to: string;
  subject: string;
  text: string;
  html: string;
  inline?: InlineImage[];
}): Promise<SendResult> {
  if (mode === 'memory') {
    outbox.push({ ...opts });
    return { delivered: true, transport: 'memory', message_id: `memory-${outbox.length}` };
  }
  if (mode === 'elasticemail') {
    return sendViaElasticEmail(opts);
  }
  if (mode === 'brevo') {
    return sendViaBrevo(opts);
  }
  if (mode === 'mailjet') {
    return sendViaMailjet(opts);
  }
  if (!transporter) {
    console.log(`[mail] (not configured) to=${opts.to} subject=${opts.subject}\n${opts.text}`);
    return { delivered: false, transport: 'log' };
  }
  try {
    const info = await transporter.sendMail({
      from: fromAddress(),
      to: opts.to,
      subject: opts.subject,
      text: opts.text,
      html: opts.html,
      attachments: (opts.inline ?? []).map((image) => ({
        filename: image.filename,
        content: Buffer.from(image.base64, 'base64'),
        contentType: image.contentType,
        cid: image.contentId,
      })),
    });
    const preview = mode === 'ethereal' ? nodemailer.getTestMessageUrl(info) || undefined : undefined;
    return { delivered: true, transport: mode, message_id: info.messageId, preview_url: preview };
  } catch (err: any) {
    console.error('[mail] send failed:', err?.message || err);
    return { delivered: false, transport: mode, error: err?.message || String(err) };
  }
}

function shell(inner: string, options: { footerUrl?: boolean; logo?: string } = {}): string {
  const logo = options.logo ?? '';
  const footer =
    options.footerUrl === false
      ? `<p style="font-size:12px;color:#8a8f98;margin:0">${env.appName}</p>`
      : `<p style="font-size:12px;color:#8a8f98;margin:0">${env.appName} · ${env.publicBaseUrl}</p>`;
  return `<!doctype html><html><body style="margin:0;background:#0f1115;padding:24px;font-family:-apple-system,Segoe UI,Roboto,Helvetica,Arial,sans-serif">
  <div style="max-width:520px;margin:0 auto;background:#ffffff;border-radius:14px;padding:28px;color:#12151c">
    ${logo}
    <div style="font-size:13px;letter-spacing:.18em;color:#8a8f98;font-weight:700">${env.appName}</div>
    ${inner}
    <hr style="border:none;border-top:1px solid #eceef2;margin:24px 0 12px" />
    ${footer}
  </div></body></html>`;
}

/** A person's name goes into HTML mail, so it is escaped like any other input. */
function esc(value: string | null | undefined): string {
  if (!value) return '';
  return String(value)
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;')
    .replace(/'/g, '&#39;');
}

/**
 * The six digits, as text a person can select with a thumb.
 *
 * They are a plain text node in a monospace face on their own line: not an
 * image, not inside a link, and not split by markup, so a long press selects
 * exactly the digits. A table carries the background because Gmail drops some
 * block styling but keeps a table cell, and the select rules are repeated
 * because a client that sets user-select:none on its own wrapper otherwise
 * takes the code away from the person it was sent to.
 */
function codeBlock(code: string): string {
  return `<table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="margin:6px 0 20px;border-collapse:separate">
      <tr><td align="center" style="background:#f4f6fa;border-radius:12px;padding:18px 10px;-webkit-user-select:text;user-select:text">
        <div style="-webkit-user-select:text;user-select:text;cursor:text;font-family:ui-monospace,SFMono-Regular,Menlo,Consolas,'Liberation Mono','Courier New',monospace;font-size:34px;line-height:40px;letter-spacing:.16em;font-weight:700;color:#12151c">${code}</div>
      </td></tr>
    </table>`;
}

export function verificationEmail(p: { name?: string | null; code: string; link: string; minutes: number; role: string }) {
  const hello = p.name ? `Hi ${esc(p.name)},` : 'Hi,';
  const roleLine = p.role === 'coach' ? 'حساب مدرب / coach account' : 'حساب عميل / client account';
  const text = [
    `${hello}`,
    ``,
    `Confirm your ${env.appName} email to finish creating your account (${roleLine}).`,
    `Your code:`,
    ``,
    `${p.code}`,
    ``,
    `Or open this link: ${p.link}`,
    ``,
    `The code and link expire in ${p.minutes} minutes. If you did not sign up, ignore this email.`,
    ``,
    `أكّد بريدك لإكمال إنشاء الحساب (${roleLine}). الكود:`,
    ``,
    `${p.code}`,
    `أو افتح الرابط: ${p.link}`,
    `صلاحية الكود ${p.minutes} دقيقة.`,
  ].join('\n');
  const html = shell(`
    <h2 style="font-size:20px;margin:14px 0 6px">Confirm your email</h2>
    <p style="color:#4a5058;font-size:14px;margin:0 0 18px">${hello} finish creating your ${roleLine}.</p>
    <p style="color:#4a5058;font-size:13px;margin:0 0 2px">Your code</p>
    ${codeBlock(p.code)}
    <p style="color:#8a8f98;font-size:12px;margin:0 0 16px;text-align:center">Press and hold the code to copy it, then paste it in the app.<br/>اضغط مطولًا على الكود لنسخه ثم الصقه في التطبيق.</p>
    <p style="text-align:center;margin:18px 0"><a href="${p.link}" style="background:#12151c;color:#fff;text-decoration:none;padding:12px 22px;border-radius:10px;font-size:14px;display:inline-block">Confirm and continue</a></p>
    <p style="color:#8a8f98;font-size:12px;margin:0 0 16px;text-align:center">Or paste this link in a browser:<br/>${p.link}</p>
    <p style="color:#8a8f98;font-size:13px;margin:0 0 6px">Expires in ${p.minutes} minutes.</p>
    <hr style="border:none;border-top:1px solid #eceef2;margin:18px 0" />
    <p style="direction:rtl;color:#4a5058;font-size:14px;margin:0 0 6px">أكّد بريدك لإكمال إنشاء حسابك. الكود فوق، والصلاحية ${p.minutes} دقيقة.</p>
  `);
  return { subject: `${env.appName}: confirm your email (${p.code})`, text, html };
}

export function passwordResetEmail(p: {
  name?: string | null;
  code: string;
  minutes: number;
  logoCid?: string | null;
}) {
  const hello = p.name ? `Hi ${esc(p.name)},` : 'Hi,';
  // This is the message that went out at 06:37, with the link taken out and the
  // mark added. Nothing else: no second language, no instruction line, and the
  // footer carries no address.
  const text = [
    hello,
    ``,
    `Reset your ${env.appName} password.`,
    `Your code: ${p.code}`,
    ``,
    `Expires in ${p.minutes} minutes. If this was not you, ignore this email.`,
  ].join('\n');
  const logo = p.logoCid
    ? `<div style="text-align:center;margin:0 0 6px"><img src="cid:${p.logoCid}" width="72" height="72" alt="${env.appName}"
         style="display:inline-block;background:#ffffff;border:0;outline:none;text-decoration:none" /></div>`
    : '';
  const html = shell(
    `
    <h2 style="font-size:20px;margin:14px 0 6px">Reset your password</h2>
    <p style="color:#4a5058;font-size:14px;margin:0 0 18px">${hello} use the code below.</p>
    <div style="font-size:34px;letter-spacing:.32em;font-weight:800;background:#f4f6fa;border-radius:12px;padding:16px;text-align:center;-webkit-user-select:text;user-select:text;cursor:text">${p.code}</div>
    <p style="color:#8a8f98;font-size:12px;margin:18px 0 0;text-align:center">Expires in ${p.minutes} minutes.</p>
  `,
    { footerUrl: false, logo },
  );
  return { subject: `${env.appName}: reset your password (${p.code})`, text, html };
}

export function coachDecisionEmail(p: { name?: string | null; approved: boolean; reason?: string | null }) {
  const text = p.approved
    ? `Good news ${p.name || ''}: your ${env.appName} coach account is approved. Open the coach app and log in.`
    : `Your ${env.appName} coach application was not approved.${p.reason ? ` Reason: ${p.reason}` : ''}`;
  const html = shell(`<h2 style="font-size:20px;margin:14px 0 6px">${p.approved ? 'Coach account approved' : 'Coach application rejected'}</h2>
  <p style="color:#4a5058;font-size:14px">${text}</p>`);
  return { subject: `${env.appName}: coach application ${p.approved ? 'approved' : 'rejected'}`, text, html };
}
