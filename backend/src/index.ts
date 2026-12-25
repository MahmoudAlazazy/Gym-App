import { createApp } from './app';
import { assertProductionConfig, env } from './env';
import { pool, one, q } from './db';
import { runMigrations } from './migrate';
import { initMailer } from './mailer';
import { hashPassword } from './auth';
import { startLiveChannel, stopLiveChannel } from './live';

async function ensureAdmin(): Promise<void> {
  const email = (process.env.ADMIN_EMAIL || '').trim().toLowerCase();
  const password = process.env.ADMIN_PASSWORD || '';
  if (!email || !password) return;
  const existing = await one<{ id: string; role: string }>(`select id, role from api.users where lower(email) = $1`, [email]);
  if (existing) {
    if (existing.role !== 'admin') {
      await q(`update api.users set role = 'admin', email_verified_at = coalesce(email_verified_at, now()) where id = $1`, [existing.id]);
      console.log(`[boot] promoted ${email} to admin`);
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
  const app = createApp();
  const server = app.listen(env.port, () => {
    console.log(`[boot] ${env.appName} API on ${env.publicBaseUrl} (port ${env.port})`);
    console.log(`[boot] Swagger UI: ${env.publicBaseUrl}/docs`);
  });
  const shutdown = async (signal: string) => {
    console.log(`[boot] ${signal} received, closing`);
    server.close();
    await stopLiveChannel().catch(() => undefined);
    await pool.end().catch(() => undefined);
    process.exit(0);
  };
  process.on('SIGTERM', () => void shutdown('SIGTERM'));
  process.on('SIGINT', () => void shutdown('SIGINT'));
}

main().catch((err) => {
  console.error('[boot] failed:', err?.message || err);
  process.exit(1);
});
