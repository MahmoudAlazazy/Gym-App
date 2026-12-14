import nodemailer, { Transporter } from 'nodemailer';
import { env } from './env';

type Mode = 'smtp' | 'ethereal' | 'log';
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
      connectionTimeout: 20_000,
      greetingTimeout: 20_000,
      socketTimeout: 30_000,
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

export async function sendMail(opts: { to: string; subject: string; text: string; html: string }): Promise<SendResult> {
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
    const preview = mode === 'ethereal' ? nodemailer.getTestMessageUrl(info) || undefined : undefined;
    return { delivered: true, transport: mode, message_id: info.messageId, preview_url: preview };
  } catch (err: any) {
    console.error('[mail] send failed:', err?.message || err);
    return { delivered: false, transport: mode, error: err?.message || String(err) };
  }
}

function shell(inner: string): string {
  return `<!doctype html><html><body style="margin:0;background:#0f1115;padding:24px;font-family:-apple-system,Segoe UI,Roboto,Helvetica,Arial,sans-serif">
  <div style="max-width:520px;margin:0 auto;background:#ffffff;border-radius:14px;padding:28px;color:#12151c">
    <div style="font-size:13px;letter-spacing:.18em;color:#8a8f98;font-weight:700">${env.appName}</div>
    ${inner}
    <hr style="border:none;border-top:1px solid #eceef2;margin:24px 0 12px" />
    <p style="font-size:12px;color:#8a8f98;margin:0">${env.appName} · ${env.publicBaseUrl}</p>
  </div></body></html>`;
}

export function verificationEmail(p: { name?: string | null; code: string; link: string; minutes: number; role: string }) {
  const hello = p.name ? `Hi ${p.name},` : 'Hi,';
  const roleLine = p.role === 'coach' ? 'حساب مدرب / coach account' : 'حساب عميل / client account';
  const text = [
    `${hello}`,
    ``,
    `Confirm your ${env.appName} email to finish creating your account (${roleLine}).`,
    `Your code: ${p.code}`,
    `Or open this link: ${p.link}`,
    ``,
    `The code and link expire in ${p.minutes} minutes. If you did not sign up, ignore this email.`,
    ``,
    `أكّد بريدك لإكمال إنشاء الحساب (${roleLine}). الكود: ${p.code}`,
    `أو افتح الرابط: ${p.link}`,
    `صلاحية الكود ${p.minutes} دقيقة.`,
  ].join('\n');
  const html = shell(`
    <h2 style="font-size:20px;margin:14px 0 6px">Confirm your email</h2>
    <p style="color:#4a5058;font-size:14px;margin:0 0 18px">${hello} finish creating your ${roleLine}.</p>
    <div style="font-size:34px;letter-spacing:.32em;font-weight:800;background:#f4f6fa;border-radius:12px;padding:16px;text-align:center">${p.code}</div>
    <p style="text-align:center;margin:18px 0"><a href="${p.link}" style="background:#12151c;color:#fff;text-decoration:none;padding:12px 22px;border-radius:10px;font-size:14px;display:inline-block">Confirm and continue</a></p>
    <p style="color:#8a8f98;font-size:12px;margin:0 0 16px;text-align:center">Or paste this link in a browser:<br/>${p.link}</p>
    <p style="color:#8a8f98;font-size:13px;margin:0 0 6px">Expires in ${p.minutes} minutes.</p>
    <hr style="border:none;border-top:1px solid #eceef2;margin:18px 0" />
    <p style="direction:rtl;color:#4a5058;font-size:14px;margin:0 0 6px">أكّد بريدك لإكمال إنشاء حسابك. الكود فوق، والصلاحية ${p.minutes} دقيقة.</p>
  `);
  return { subject: `${env.appName}: confirm your email (${p.code})`, text, html };
}

export function passwordResetEmail(p: { name?: string | null; code: string; link: string; minutes: number }) {
  const hello = p.name ? `Hi ${p.name},` : 'Hi,';
  const text = [
    hello,
    ``,
    `Reset your ${env.appName} password.`,
    `Your code: ${p.code}`,
    `Or open this link: ${p.link}`,
    ``,
    `Expires in ${p.minutes} minutes. If this was not you, ignore this email.`,
    ``,
    `إعادة تعيين كلمة السر. الكود: ${p.code}`,
    `الرابط: ${p.link}`,
  ].join('\n');
  const html = shell(`
    <h2 style="font-size:20px;margin:14px 0 6px">Reset your password</h2>
    <p style="color:#4a5058;font-size:14px;margin:0 0 18px">${hello} use the code or the link below.</p>
    <div style="font-size:34px;letter-spacing:.32em;font-weight:800;background:#f4f6fa;border-radius:12px;padding:16px;text-align:center">${p.code}</div>
    <p style="text-align:center;margin:18px 0"><a href="${p.link}" style="background:#12151c;color:#fff;text-decoration:none;padding:12px 22px;border-radius:10px;font-size:14px;display:inline-block">Choose a new password</a></p>
    <p style="color:#8a8f98;font-size:12px;margin:0;text-align:center">Expires in ${p.minutes} minutes.</p>
  `);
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
