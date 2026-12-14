import 'dotenv/config';

function str(name: string, fallback = ''): string {
  const v = process.env[name];
  return v === undefined || v === '' ? fallback : v;
}
function num(name: string, fallback: number): number {
  const v = process.env[name];
  const n = v ? Number(v) : NaN;
  return Number.isFinite(n) ? n : fallback;
}
function bool(name: string, fallback: boolean): boolean {
  const v = process.env[name];
  if (v === undefined || v === '') return fallback;
  return ['1', 'true', 'yes', 'on'].includes(v.toLowerCase());
}

export const env = {
  port: num('PORT', 8080),
  // Render injects RENDER_EXTERNAL_URL; it is the truth for the public host, so it
  // wins over a stale PUBLIC_BASE_URL left in the dashboard.
  publicBaseUrl: (
    str('RENDER_EXTERNAL_URL') ||
    str('PUBLIC_BASE_URL') ||
    `http://localhost:${num('PORT', 8080)}`
  ).replace(/\/+$/, ''),
  appName: str('APP_NAME', 'FIT CLUB'),
  corsOrigins: str('CORS_ORIGINS', '*'),

  databaseUrl: str('DATABASE_URL'),
  databaseSsl: bool('DATABASE_SSL', true),
  runMigrations: bool('RUN_MIGRATIONS', true),

  jwtSecret: str('JWT_SECRET', 'dev-only-secret-change-me'),
  accessTokenTtl: num('ACCESS_TOKEN_TTL', 900),
  refreshTokenTtlDays: num('REFRESH_TOKEN_TTL_DAYS', 30),
  verificationCodeTtlMinutes: num('VERIFICATION_CODE_TTL_MINUTES', 30),
  passwordResetTtlMinutes: num('PASSWORD_RESET_TTL_MINUTES', 60),

  mailFrom: str('MAIL_FROM', 'FIT CLUB <no-reply@localhost>'),
  smtpHost: str('SMTP_HOST'),
  smtpPort: num('SMTP_PORT', 587),
  smtpSecure: bool('SMTP_SECURE', false),
  smtpUser: str('SMTP_USER'),
  smtpPass: str('SMTP_PASS'),
  smtpTransport: str('SMTP_TRANSPORT', ''), // '', 'smtp' or 'ethereal'

  // HTTPS mail provider. Free hosts block the SMTP ports, so this is the transport that works
  // there; when the key is set it wins over SMTP.
  brevoApiKey: str('BREVO_API_KEY', ''),
  brevoApiUrl: str('BREVO_API_URL', 'https://api.brevo.com/v3/smtp/email'),

  // Mailjet, same idea: HTTPS only, so it works where the SMTP ports are closed.
  mailjetApiKey: str('MAILJET_API_KEY', ''),
  mailjetApiSecret: str('MAILJET_API_SECRET', ''),
  mailjetApiUrl: str('MAILJET_API_URL', 'https://api.mailjet.com/v3.1/send'),

  // Elastic Email: HTTPS API, one header, no SMTP ports and no domain needed.
  elasticEmailApiKey: str('ELASTICEMAIL_API_KEY', ''),
  elasticEmailApiUrl: str('ELASTICEMAIL_API_URL', 'https://api.elasticemail.com/v4/emails/transactional'),

  // Launch-phase switch. With this false a signup creates an active account
  // immediately and returns a session, because no sender is verified yet. With
  // it true the pending-registration + emailed code flow runs unchanged.
  requireEmailVerification: bool('REQUIRE_EMAIL_VERIFICATION', false),

  // Force one transport ('smtp', 'mailjet', 'brevo', 'elasticemail' or 'log').
  // Empty picks the first provider that has credentials, so a key in the
  // environment is enough.
  mailProvider: str('MAIL_PROVIDER', '').toLowerCase(),

  // Google Sign-In: comma-separated OAuth client ids the ID token may be issued for
  // (the Web/Server client id is the one Android and iOS apps receive).
  googleClientIds: str('GOOGLE_CLIENT_IDS')
    .split(',')
    .map((v) => v.trim())
    .filter(Boolean),
};

export const isProd = process.env.NODE_ENV === 'production';
