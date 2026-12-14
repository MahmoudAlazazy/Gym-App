"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
const app_1 = require("./app");
const env_1 = require("./env");
const db_1 = require("./db");
const migrate_1 = require("./migrate");
const mailer_1 = require("./mailer");
const auth_1 = require("./auth");
async function ensureAdmin() {
    const email = (process.env.ADMIN_EMAIL || '').trim().toLowerCase();
    const password = process.env.ADMIN_PASSWORD || '';
    if (!email || !password)
        return;
    const existing = await (0, db_1.one)(`select id, role from api.users where lower(email) = $1`, [email]);
    if (existing) {
        if (existing.role !== 'admin') {
            await (0, db_1.q)(`update api.users set role = 'admin', email_verified_at = coalesce(email_verified_at, now()) where id = $1`, [existing.id]);
            console.log(`[boot] promoted ${email} to admin`);
        }
        return;
    }
    await (0, db_1.q)(`insert into api.users (email, password_hash, role, full_name, email_verified_at) values ($1,$2,'admin',$3,now())`, [email, await (0, auth_1.hashPassword)(password), 'Super Admin']);
    console.log(`[boot] created admin account ${email}`);
}
async function main() {
    (0, env_1.assertProductionConfig)();
    if (!env_1.env.databaseUrl) {
        console.error('[boot] DATABASE_URL is not set');
        process.exit(1);
    }
    if (env_1.env.runMigrations) {
        await (0, migrate_1.runMigrations)();
    }
    await ensureAdmin();
    await (0, mailer_1.initMailer)();
    const app = (0, app_1.createApp)();
    const server = app.listen(env_1.env.port, () => {
        console.log(`[boot] ${env_1.env.appName} API on ${env_1.env.publicBaseUrl} (port ${env_1.env.port})`);
        console.log(`[boot] Swagger UI: ${env_1.env.publicBaseUrl}/docs`);
    });
    const shutdown = async (signal) => {
        console.log(`[boot] ${signal} received, closing`);
        server.close();
        await db_1.pool.end().catch(() => undefined);
        process.exit(0);
    };
    process.on('SIGTERM', () => void shutdown('SIGTERM'));
    process.on('SIGINT', () => void shutdown('SIGINT'));
}
main().catch((err) => {
    console.error('[boot] failed:', err?.message || err);
    process.exit(1);
});
