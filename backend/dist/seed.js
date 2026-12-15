"use strict";
var __importDefault = (this && this.__importDefault) || function (mod) {
    return (mod && mod.__esModule) ? mod : { "default": mod };
};
Object.defineProperty(exports, "__esModule", { value: true });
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
    const done = new Set((await db_1.pool.query(`select name from api._seeds`)).rows.map((r) => r.name));
    const files = fs_1.default.readdirSync(SEEDS_DIR).filter((f) => f.endsWith('.sql')).sort();
    for (const file of files) {
        if (done.has(file)) {
            console.log(`[seed] ${file} already applied`);
            continue;
        }
        const sql = fs_1.default.readFileSync(path_1.default.join(SEEDS_DIR, file), 'utf8');
        console.log(`[seed] applying ${file} (${Math.round(sql.length / 1024)} KB)`);
        const started = Date.now();
        await db_1.pool.query(sql);
        await db_1.pool.query(`insert into api._seeds (name) values ($1)`, [file]);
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
