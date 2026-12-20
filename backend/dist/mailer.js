"use strict";
var __importDefault = (this && this.__importDefault) || function (mod) {
    return (mod && mod.__esModule) ? mod : { "default": mod };
};
Object.defineProperty(exports, "__esModule", { value: true });
exports.mailOutbox = mailOutbox;
exports.clearMailOutbox = clearMailOutbox;
exports.mailMode = mailMode;
exports.fromAddress = fromAddress;
exports.initMailer = initMailer;
exports.sendMail = sendMail;
exports.verificationEmail = verificationEmail;
exports.passwordResetEmail = passwordResetEmail;
exports.coachDecisionEmail = coachDecisionEmail;
const nodemailer_1 = __importDefault(require("nodemailer"));
const env_1 = require("./env");
/// MAIL_PROVIDER=memory keeps every message in this list and sends nothing.
///
/// It exists so a test can drive the real signup and reset code paths and read
/// the message that would have gone out, including the six-digit code, without a
/// provider account and without a single byte leaving the machine.
const outbox = [];
function mailOutbox() {
    return outbox;
}
function clearMailOutbox() {
    outbox.length = 0;
}
let transporter = null;
let mode = 'log';
function mailMode() {
    return mode;
}
/** From address that SMTP will actually accept (Gmail rewrites anything else). */
function fromAddress() {
    const user = env_1.env.smtpUser;
    if (user.includes('@gmail.com') && !env_1.env.mailFrom.includes(user)) {
        return `${env_1.env.appName} <${user}>`;
    }
    return env_1.env.mailFrom;
}
async function initMailer() {
    // Free hosts (Render included) block outbound SMTP ports 25, 465 and 587, so an HTTPS
    // provider is the only transport that works there. A provider wins over SMTP when both
    // are configured; MAIL_PROVIDER forces one when several keys are present.
    const allows = (name) => env_1.env.mailProvider === '' || env_1.env.mailProvider === name;
    // The memory transport is chosen explicitly, never by default: a missing key
    // must not quietly turn into "pretend it was sent".
    if (env_1.env.mailProvider === 'memory') {
        mode = 'memory';
        console.warn('[mail] MAIL_PROVIDER=memory: messages are kept in process, not sent');
        return;
    }
    if (allows('elasticemail') && env_1.env.elasticEmailApiKey) {
        mode = 'elasticemail';
        console.log('[mail] using the Elastic Email HTTPS API (no SMTP ports involved)');
        return;
    }
    if (allows('mailjet') && env_1.env.mailjetApiKey && env_1.env.mailjetApiSecret) {
        mode = 'mailjet';
        console.log('[mail] using the Mailjet HTTPS API (no SMTP ports involved)');
        return;
    }
    if (allows('brevo') && env_1.env.brevoApiKey) {
        mode = 'brevo';
        console.log('[mail] using the Brevo HTTPS API (no SMTP ports involved)');
        return;
    }
    if (env_1.env.mailProvider === 'log') {
        mode = 'log';
        console.warn('[mail] MAIL_PROVIDER=log: emails are logged, not sent');
        return;
    }
    if (env_1.env.smtpTransport === 'ethereal') {
        const acc = await nodemailer_1.default.createTestAccount();
        transporter = nodemailer_1.default.createTransport({
            host: acc.smtp.host,
            port: acc.smtp.port,
            secure: acc.smtp.secure,
            auth: { user: acc.user, pass: acc.pass },
        });
        mode = 'ethereal';
        console.log('[mail] using an Ethereal test inbox (no real delivery)');
        return;
    }
    if (env_1.env.smtpHost) {
        transporter = nodemailer_1.default.createTransport({
            host: env_1.env.smtpHost,
            port: env_1.env.smtpPort,
            secure: env_1.env.smtpSecure,
            requireTLS: !env_1.env.smtpSecure && env_1.env.smtpPort === 587,
            auth: env_1.env.smtpUser ? { user: env_1.env.smtpUser, pass: env_1.env.smtpPass } : undefined,
            connectionTimeout: 8_000,
            greetingTimeout: 8_000,
            socketTimeout: 15_000,
        });
        mode = 'smtp';
        try {
            await transporter.verify();
            console.log(`[mail] SMTP ready at ${env_1.env.smtpHost}:${env_1.env.smtpPort} as ${env_1.env.smtpUser || '(no auth)'}`);
        }
        catch (err) {
            console.error('[mail] SMTP verify failed:', err?.message || err);
        }
        return;
    }
    mode = 'log';
    console.warn('[mail] SMTP_HOST is not set: emails will be logged, not sent');
}
async function sendViaBrevo(opts) {
    const from = fromAddress();
    const match = from.match(/^\s*(.*?)\s*<([^>]+)>\s*$/);
    const sender = match ? { name: match[1] || env_1.env.appName, email: match[2] } : { name: env_1.env.appName, email: from };
    try {
        const res = await fetch(env_1.env.brevoApiUrl, {
            method: 'POST',
            headers: {
                'api-key': env_1.env.brevoApiKey,
                'content-type': 'application/json',
                accept: 'application/json',
            },
            body: JSON.stringify({
                sender,
                to: [{ email: opts.to }],
                subject: opts.subject,
                htmlContent: opts.html,
                textContent: opts.text,
            }),
            signal: AbortSignal.timeout(10_000),
        });
        const body = await res.json().catch(() => ({}));
        if (!res.ok) {
            const message = body?.message || `HTTP ${res.status}`;
            console.error('[mail] brevo rejected the message:', message);
            return { delivered: false, transport: 'brevo', error: message };
        }
        return { delivered: true, transport: 'brevo', message_id: body?.messageId };
    }
    catch (err) {
        const message = err?.message || String(err);
        console.error('[mail] brevo send failed:', message);
        return { delivered: false, transport: 'brevo', error: message };
    }
}
async function sendViaMailjet(opts) {
    const from = fromAddress();
    const match = from.match(/^\s*(.*?)\s*<([^>]+)>\s*$/);
    const sender = match
        ? { Email: match[2], Name: match[1] || env_1.env.appName }
        : { Email: from, Name: env_1.env.appName };
    const auth = Buffer.from(`${env_1.env.mailjetApiKey}:${env_1.env.mailjetApiSecret}`).toString('base64');
    try {
        const res = await fetch(env_1.env.mailjetApiUrl, {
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
        const body = await res.json().catch(() => ({}));
        const first = body?.Messages?.[0];
        if (!res.ok || (first && first.Status === 'error')) {
            const message = first?.Errors?.map((e) => e.ErrorMessage).join('; ') ||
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
    }
    catch (err) {
        const message = err?.message || String(err);
        console.error('[mail] mailjet send failed:', message);
        return { delivered: false, transport: 'mailjet', error: message };
    }
}
async function sendViaElasticEmail(opts) {
    try {
        const res = await fetch(env_1.env.elasticEmailApiUrl, {
            method: 'POST',
            headers: {
                'X-API-KEY': env_1.env.elasticEmailApiKey,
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
        const body = await res.json().catch(() => ({}));
        if (!res.ok) {
            const message = body?.Error || body?.error || `HTTP ${res.status}`;
            console.error('[mail] elastic email rejected the message:', message);
            return { delivered: false, transport: 'elasticemail', error: message };
        }
        return { delivered: true, transport: 'elasticemail', message_id: body?.MessageID || body?.TransactionID };
    }
    catch (err) {
        const message = err?.message || String(err);
        console.error('[mail] elastic email send failed:', message);
        return { delivered: false, transport: 'elasticemail', error: message };
    }
}
async function sendMail(opts) {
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
        });
        const preview = mode === 'ethereal' ? nodemailer_1.default.getTestMessageUrl(info) || undefined : undefined;
        return { delivered: true, transport: mode, message_id: info.messageId, preview_url: preview };
    }
    catch (err) {
        console.error('[mail] send failed:', err?.message || err);
        return { delivered: false, transport: mode, error: err?.message || String(err) };
    }
}
function shell(inner, options = {}) {
    const footer = options.footerUrl === false
        ? `<p style="font-size:12px;color:#8a8f98;margin:0">${env_1.env.appName}</p>`
        : `<p style="font-size:12px;color:#8a8f98;margin:0">${env_1.env.appName} · ${env_1.env.publicBaseUrl}</p>`;
    return `<!doctype html><html><body style="margin:0;background:#0f1115;padding:24px;font-family:-apple-system,Segoe UI,Roboto,Helvetica,Arial,sans-serif">
  <div style="max-width:520px;margin:0 auto;background:#ffffff;border-radius:14px;padding:28px;color:#12151c">
    <div style="font-size:13px;letter-spacing:.18em;color:#8a8f98;font-weight:700">${env_1.env.appName}</div>
    ${inner}
    <hr style="border:none;border-top:1px solid #eceef2;margin:24px 0 12px" />
    ${footer}
  </div></body></html>`;
}
/** A person's name goes into HTML mail, so it is escaped like any other input. */
function esc(value) {
    if (!value)
        return '';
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
function codeBlock(code) {
    return `<table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="margin:6px 0 20px;border-collapse:separate">
      <tr><td align="center" style="background:#f4f6fa;border-radius:12px;padding:18px 10px;-webkit-user-select:text;user-select:text">
        <div style="-webkit-user-select:text;user-select:text;cursor:text;font-family:ui-monospace,SFMono-Regular,Menlo,Consolas,'Liberation Mono','Courier New',monospace;font-size:34px;line-height:40px;letter-spacing:.16em;font-weight:700;color:#12151c">${code}</div>
      </td></tr>
    </table>`;
}
/**
 * The code and nothing clickable: the person types the six digits in the app.
 * No link, no button, and no address in the footer, so nothing in the message
 * can be tapped by mistake or forwarded as a way in.
 */
function verificationEmail(p) {
    const hello = p.name ? `Hi ${esc(p.name)},` : 'Hi,';
    // English only, in both languages' blocks: the role is a word in the sentence
    // he reads first, and a half-Arabic line is neither language.
    const roleLine = p.role === 'coach' ? 'coach account' : 'client account';
    const text = [
        `${hello}`,
        ``,
        `Confirm your ${env_1.env.appName} email to finish creating your ${roleLine}.`,
        `Your code:`,
        ``,
        `${p.code}`,
        ``,
        `The code expires in ${p.minutes} minutes. If you did not sign up, ignore this email.`,
        ``,
        `أكّد بريدك لإكمال إنشاء حسابك. الكود:`,
        ``,
        `${p.code}`,
        `صلاحية الكود ${p.minutes} دقيقة.`,
    ].join('\n');
    const html = shell(`
    <h2 style="font-size:20px;margin:14px 0 6px">Confirm your email</h2>
    <p style="color:#4a5058;font-size:14px;margin:0 0 18px">${hello} finish creating your ${roleLine}.</p>
    <p style="color:#4a5058;font-size:13px;margin:0 0 2px">Your code</p>
    ${codeBlock(p.code)}
    <p style="color:#8a8f98;font-size:12px;margin:0 0 16px;text-align:center">Press and hold the code to copy it, then paste it in the app.<br/>اضغط مطولًا على الكود لنسخه ثم الصقه في التطبيق.</p>
    <p style="color:#8a8f98;font-size:13px;margin:0 0 6px">Expires in ${p.minutes} minutes.</p>
    <hr style="border:none;border-top:1px solid #eceef2;margin:18px 0" />
    <p style="direction:rtl;color:#4a5058;font-size:14px;margin:0 0 6px">أكّد بريدك لإكمال إنشاء حسابك. الكود فوق، والصلاحية ${p.minutes} دقيقة.</p>
  `, { footerUrl: false });
    return { subject: `${env_1.env.appName}: confirm your email (${p.code})`, text, html };
}
function passwordResetEmail(p) {
    const hello = p.name ? `Hi ${esc(p.name)},` : 'Hi,';
    // This is the message that went out at 06:37 with the link taken out: four
    // lines and the code, no second language, no instruction line, no image, and
    // no address in the footer.
    const text = [
        hello,
        ``,
        `Reset your ${env_1.env.appName} password.`,
        `Your code: ${p.code}`,
        ``,
        `Expires in ${p.minutes} minutes. If this was not you, ignore this email.`,
    ].join('\n');
    const html = shell(`
    <h2 style="font-size:20px;margin:14px 0 6px">Reset your password</h2>
    <p style="color:#4a5058;font-size:14px;margin:0 0 18px">${hello} use the code below.</p>
    <div style="font-size:34px;letter-spacing:.32em;font-weight:800;background:#f4f6fa;border-radius:12px;padding:16px;text-align:center;-webkit-user-select:text;user-select:text;cursor:text">${p.code}</div>
    <p style="color:#8a8f98;font-size:12px;margin:18px 0 0;text-align:center">Expires in ${p.minutes} minutes.</p>
  `, { footerUrl: false });
    return { subject: `${env_1.env.appName}: reset your password (${p.code})`, text, html };
}
function coachDecisionEmail(p) {
    const text = p.approved
        ? `Good news ${p.name || ''}: your ${env_1.env.appName} coach account is approved. Open the coach app and log in.`
        : `Your ${env_1.env.appName} coach application was not approved.${p.reason ? ` Reason: ${p.reason}` : ''}`;
    const html = shell(`<h2 style="font-size:20px;margin:14px 0 6px">${p.approved ? 'Coach account approved' : 'Coach application rejected'}</h2>
  <p style="color:#4a5058;font-size:14px">${text}</p>`);
    return { subject: `${env_1.env.appName}: coach application ${p.approved ? 'approved' : 'rejected'}`, text, html };
}
