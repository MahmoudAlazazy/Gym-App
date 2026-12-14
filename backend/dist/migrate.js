"use strict";
var __importDefault = (this && this.__importDefault) || function (mod) {
    return (mod && mod.__esModule) ? mod : { "default": mod };
};
Object.defineProperty(exports, "__esModule", { value: true });
exports.runMigrations = runMigrations;
const fs_1 = __importDefault(require("fs"));
const path_1 = __importDefault(require("path"));
const db_1 = require("./db");
const MIGRATIONS_DIR = path_1.default.join(__dirname, '..', 'migrations');
async function runMigrations() {
    const schema = await db_1.pool.query(`select 1 from pg_namespace where nspname = 'api'`);
    if (!schema.rowCount) {
        await db_1.pool.query(`create schema api`);
    }
    await db_1.pool.query(`create table if not exists api._migrations (name text primary key, applied_at timestamptz not null default now())`);
    const applied = new Set((await (0, db_1.q)(`select name from api._migrations`)).map((r) => r.name));
    const files = fs_1.default.readdirSync(MIGRATIONS_DIR).filter((f) => f.endsWith('.sql')).sort();
    for (const file of files) {
        if (applied.has(file))
            continue;
        const sql = fs_1.default.readFileSync(path_1.default.join(MIGRATIONS_DIR, file), 'utf8');
        console.log(`[migrate] applying ${file}`);
        const client = await db_1.pool.connect();
        try {
            await client.query('begin');
            await client.query(sql);
            await client.query(`insert into api._migrations (name) values ($1)`, [file]);
            await client.query('commit');
        }
        catch (err) {
            await client.query('rollback').catch(() => undefined);
            throw err;
        }
        finally {
            client.release();
        }
    }
    console.log('[migrate] up to date');
}
if (require.main === module) {
    runMigrations()
        .then(() => process.exit(0))
        .catch((err) => {
        console.error('[migrate] failed:', err?.message || err);
        process.exit(1);
    });
}
