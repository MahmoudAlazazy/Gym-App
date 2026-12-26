import fs from 'node:fs';
import pg from 'pg';
const url = fs.readFileSync('/tmp/dburl.txt','utf8').trim().replace(/[?&]sslmode=[^&]*/g,'');
const db = new pg.Client({ connectionString: url, ssl: { rejectUnauthorized: false } });
await db.connect();
const want = ['users','coaches','plans','subscriptions','training_programs','program_days','workouts','workout_exercises','workout_assignments','workout_logs','workout_exercise_status','chat_messages','goal_profiles','client_trials','sessions','refresh_tokens','password_resets'];
for (const t of want) {
  const r = await db.query(`select column_name, data_type, is_nullable, column_default from information_schema.columns where table_schema='api' and table_name=$1 order by ordinal_position`, [t]);
  console.log('##', t, '::', r.rows.map(c=>`${c.column_name}${c.is_nullable==='NO'?'!':''}:${c.data_type.replace('character varying','varchar').replace('timestamp with time zone','tstz').replace('double precision','float')}`).join(' | '));
}
await db.end();
