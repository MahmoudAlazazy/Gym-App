"use strict";
var __importDefault = (this && this.__importDefault) || function (mod) {
    return (mod && mod.__esModule) ? mod : { "default": mod };
};
Object.defineProperty(exports, "__esModule", { value: true });
const crypto_1 = __importDefault(require("crypto"));
const fs_1 = __importDefault(require("fs"));
const path_1 = __importDefault(require("path"));
const db_1 = require("./db");
const SEEDS_DIR = path_1.default.join(__dirname, '..', 'seeds');
/**
 * Optional data seeds (the exercise catalogue). Kept out of migrations so a
 * deploy boots fast; run it once with `npm run seed`.
 */
async function main() {
    await db_1.pool.query(`create table if not exists api._seeds (name text primary key, applied_at timestamptz not null default now())`);
    // A seed that changed is applied again: the files insert only what is
    // missing, so re-running one adds the new rows instead of duplicating the old.
    await db_1.pool.query(`alter table api._seeds add column if not exists hash text`);
    const applied = new Map((await db_1.pool.query(`select name, hash from api._seeds`)).rows.map((r) => [r.name, r.hash]));
    const files = fs_1.default.readdirSync(SEEDS_DIR).filter((f) => f.endsWith('.sql')).sort();
    for (const file of files) {
        const sql = fs_1.default.readFileSync(path_1.default.join(SEEDS_DIR, file), 'utf8');
        const hash = crypto_1.default.createHash('sha256').update(sql).digest('hex');
        if (applied.has(file) && applied.get(file) === hash) {
            console.log(`[seed] ${file} already applied`);
            continue;
        }
        console.log(`[seed] applying ${file} (${Math.round(sql.length / 1024)} KB)`);
        const started = Date.now();
        await db_1.pool.query(sql);
        await db_1.pool.query(`insert into api._seeds (name, hash) values ($1, $2)
       on conflict (name) do update set hash = excluded.hash, applied_at = now()`, [file, hash]);
        console.log(`[seed] ${file} done in ${Math.round((Date.now() - started) / 1000)}s`);
    }
    const count = await db_1.pool.query(`select (select count(*)::int from api.exercise_catalogue) as exercises,
            (select count(*)::int from api.foods) as foods`);
    console.log(`[seed] exercise catalogue rows: ${count.rows[0].exercises}, food catalogue rows: ${count.rows[0].foods}`);
}
main()
    .then(() => process.exit(0))
    .catch((err) => {
    console.error('[seed] failed:', err?.message || err);
    process.exit(1);
});
