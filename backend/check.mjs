import pg from 'pg';
import fs from 'node:fs';
for (const line of fs.readFileSync('.env','utf8').split('\n')) { const m = line.match(/^([A-Z_]+)=(.*)$/); if (m) process.env[m[1]] = m[2].replace(/^"|"$/g,''); }
const url = new URL(process.env.DATABASE_URL); url.searchParams.set('sslmode','no-verify');
const c = new pg.Client({ connectionString: url.toString() }); await c.connect();
const CLIENT='59eba319-3825-438f-82b7-eecec99af56b';
const r = await c.query(`select completed_at, count(*) from api.workout_logs where client_id=$1 group by 1 order by 1 desc limit 8`,[CLIENT]);
console.log(r.rows.map(x=>`${x.completed_at.toISOString()} n=${x.count}`).join('\n'));
const a = await c.query(`select id, workout_id, scheduled_for::text, status from api.workout_assignments where client_id=$1 and scheduled_for >= current_date - 6 order by scheduled_for`,[CLIENT]);
console.log(a.rows);
await c.end();
