"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.pool = void 0;
exports.q = q;
exports.one = one;
exports.scalar = scalar;
exports.tx = tx;
exports.ping = ping;
const pg_1 = require("pg");
const env_1 = require("./env");
/** pg 8.16+ treats sslmode=require as verify-full; Supabase's pooler uses a
 *  chain Node does not trust out of the box, so relax it to no-verify and keep
 *  the explicit ssl option below. */
function normalizeUrl(url) {
    return url.replace(/sslmode=(require|prefer|verify-ca)/g, 'sslmode=no-verify');
}
exports.pool = new pg_1.Pool({
    connectionString: normalizeUrl(env_1.env.databaseUrl),
    ssl: env_1.env.databaseSsl ? { rejectUnauthorized: false } : undefined,
    max: Number(process.env.PGPOOL_MAX || 6),
    idleTimeoutMillis: 30_000,
    connectionTimeoutMillis: 15_000,
    application_name: 'fitclub-api',
});
exports.pool.on('error', (err) => {
    console.error('[db] idle client error', err.message);
});
async function q(text, params = []) {
    const res = await exports.pool.query(text, params);
    return res.rows;
}
async function one(text, params = []) {
    const rows = await q(text, params);
    return rows[0] ?? null;
}
async function scalar(text, params = []) {
    const row = await one(text, params);
    if (!row)
        return null;
    const keys = Object.keys(row);
    return keys.length ? row[keys[0]] : null;
}
async function tx(fn) {
    const client = await exports.pool.connect();
    try {
        await client.query('begin');
        const out = await fn(client);
        await client.query('commit');
        return out;
    }
    catch (err) {
        try {
            await client.query('rollback');
        }
        catch { /* ignore */ }
        throw err;
    }
    finally {
        client.release();
    }
}
async function ping() {
    try {
        await exports.pool.query('select 1');
        return true;
    }
    catch {
        return false;
    }
}
