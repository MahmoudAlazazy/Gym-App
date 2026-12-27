import { createApp } from './app';
import { assertProductionConfig, env } from './env';
import { pool, one, q } from './db';
import { runMigrations } from './migrate';
import { initMailer } from './mailer';
import { hashPassword } from './auth';
import { startLiveChannel, stopLiveChannel } from './live';
import { registerRecurring, startWorker, stopWorker } from './jobs';
import './retention';
import './lifecycle';
import { registerJob } from './jobs';
import { sweepRateLimits } from './ratelimit';
import { logError } from './errors';

async function ensureAdmin(): Promise<void> {
  const email = (process.env.ADMIN_EMAIL || '').trim().toLowerCase();
  const password = process.env.ADMIN_PASSWORD || '';
  if (!email || !password) return;
  const existing = await one<{ id: string; role: string }>(`select id, role from api.users where lower(email) = $1`, [email]);
  if (existing) {
    // Never a silent promotion: a typo in ADMIN_EMAIL used to turn whichever
    // account held that address into an admin on the next boot, with no audit
    // line. The address is logged and left alone; making someone an admin is a
    // deliberate act through the admin API, which writes the audit trail.
    if (existing.role !== 'admin') {
      console.warn(`[boot] ADMIN_EMAIL ${email} belongs to a ${existing.role} account; not promoting it`);
    }
    return;
  }
  await q(
    `insert into api.users (email, password_hash, role, full_name, email_verified_at) values ($1,$2,'admin',$3,now())`,
    [email, await hashPassword(password), 'Super Admin'],
  );
  console.log(`[boot] created admin account ${email}`);
}

async function main(): Promise<void> {
  assertProductionConfig();
  if (!env.databaseUrl) {
    console.error('[boot] DATABASE_URL is not set');
    process.exit(1);
  }
  if (env.runMigrations) {
    await runMigrations();
  }
  await ensureAdmin();
  await initMailer();
  // The chat's live channel: one LISTEN connection, held for the process's life.
  await startLiveChannel();
  // Deliveries that outlive the request they came from.
  startWorker();
  // Work that has to happen on a cadence: history leaves the hot tables, and a
  // paid period that ended becomes an `expired` row instead of a calculation.
  registerRecurring('retention.chat', 360);
  registerRecurring('retention.errors', 360);
  registerRecurring('subscriptions.expire', 60);
  registerRecurring('ratelimit.sweep', 15);
  // The shared limiter's rows expire with their window; this is what removes them.
  registerJob('ratelimit.sweep', async () => {
    await sweepRateLimits();
  });
  const app = createApp();
  const server = app.listen(env.port, () => {
    console.log(`[boot] ${env.appName} API on ${env.publicBaseUrl} (port ${env.port})`);
    console.log(`[boot] Swagger UI: ${env.publicBaseUrl}/docs`);
  });
  const shutdown = async (signal: string) => {
    console.log(`[boot] ${signal} received, closing`);
    server.close();
    stopWorker();
    await stopLiveChannel().catch(() => undefined);
    await pool.end().catch(() => undefined);
    process.exit(0);
  };
  process.on('SIGTERM', () => void shutdown('SIGTERM'));
  process.on('SIGINT', () => void shutdown('SIGINT'));
}

// A fault outside any request still has to be readable afterwards.
process.on('unhandledRejection', (reason: any) => {
  logError({
    message: reason?.message || String(reason),
    stack: reason?.stack ?? null,
    source: 'process',
  });
  console.error('[boot] unhandled rejection', reason?.message || reason);
});
process.on('uncaughtException', (error: any) => {
  logError({ message: error?.message || String(error), stack: error?.stack ?? null, source: 'process' });
  console.error('[boot] uncaught exception', error?.message || error);
});

main().catch((err) => {
  logError({ message: err?.message || String(err), stack: err?.stack ?? null, source: 'process' });
  console.error('[boot] failed:', err?.message || err);
  process.exit(1);
});
