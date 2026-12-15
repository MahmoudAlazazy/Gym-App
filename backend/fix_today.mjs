import pg from 'pg';
import fs from 'node:fs';
for (const line of fs.readFileSync('.env','utf8').split('\n')) { const m = line.match(/^([A-Z_]+)=(.*)$/); if (m) process.env[m[1]] = m[2].replace(/^"|"$/g,''); }
const url = new URL(process.env.DATABASE_URL); url.searchParams.set('sslmode','no-verify');
const c = new pg.Client({ connectionString: url.toString() }); await c.connect();
const CLIENT='59eba319-3825-438f-82b7-eecec99af56b';
const a = (await c.query(`select id from api.workout_assignments where client_id=$1 and scheduled_for=current_date order by created_at desc limit 1`,[CLIENT])).rows[0];
await c.query(`delete from api.workout_logs where assignment_id=$1`,[a.id]);
await c.query(`update api.workout_assignments set status='scheduled', completed_at=null, started_at=null where id=$1`,[a.id]);
console.log('today assignment back to scheduled', a.id);
await c.end();
