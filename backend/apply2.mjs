import { readFileSync } from 'node:fs';
import pg from 'pg';
const url = readFileSync('/tmp/dburl.txt','utf8').trim().split('?')[0];
const c = new pg.Client({connectionString: url, ssl: {rejectUnauthorized:false}});
await c.connect();
await c.query(readFileSync('migrations/051_workout_exercise_note.sql','utf8'));
const r = await c.query(`select column_name from information_schema.columns where table_schema='api' and table_name='workout_exercises' and column_name='note'`);
console.log('note column:', JSON.stringify(r.rows));
await c.end();
