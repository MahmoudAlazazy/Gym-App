import fs from 'node:fs';
import pg from 'pg';
const url = fs.readFileSync('/tmp/dburl.txt','utf8').trim().replace(/[?&]sslmode=[^&]*/g,'');
const db = new pg.Client({ connectionString: url, ssl: { rejectUnauthorized: false } });
await db.connect();
const r = await db.query(`select table_name, column_name, column_default from information_schema.columns where table_schema='api' and is_nullable='NO' and column_default is null and table_name = any($1) order by table_name, ordinal_position`, [['users','coaches','plans','subscriptions','training_programs','program_days','workouts','workout_exercises','workout_assignments','workout_logs','chat_messages','goal_profiles']]);
const m={}; for (const row of r.rows) (m[row.table_name] ||= []).push(row.column_name);
for (const k in m) console.log(k, '=>', m[k].join(','));
await db.end();
