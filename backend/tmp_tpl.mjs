import fs from 'node:fs';
import pg from 'pg';
const url = fs.readFileSync('/tmp/dburl.txt','utf8').trim().replace(/[?&]sslmode=[^&]*/g,'');
const db = new pg.Client({ connectionString: url, ssl: { rejectUnauthorized: false } });
await db.connect();
const coach='a85e6daf-a25c-4570-a619-47d3e9f3abf6';
console.log('COACH USER', JSON.stringify((await db.query('select id,email,role,full_name,status,email_verified_at,token_version,phone,avatar_url from api.users where id=$1',[coach])).rows[0]));
console.log('COACH ROW', JSON.stringify((await db.query('select * from api.coaches where user_id=$1',[coach])).rows[0]));
console.log('PLANS', JSON.stringify((await db.query('select id,name,name_ar,price_cents,currency,interval_months,sessions_per_month,features,features_ar,is_active,sort_order,review_status,audience,description from api.plans where coach_id=$1',[coach])).rows));
console.log('SUBS', JSON.stringify((await db.query('select id,client_id,plan_id,status,started_at,current_period_end,created_at from api.subscriptions where coach_id=$1',[coach])).rows));
console.log('PROGRAMS', JSON.stringify((await db.query('select * from api.training_programs where coach_id=$1',[coach])).rows));
const prog=(await db.query('select id from api.training_programs where coach_id=$1 limit 1',[coach])).rows[0];
if(prog){console.log('DAYS', JSON.stringify((await db.query('select * from api.program_days where program_id=$1 order by week_index,day_of_week',[prog.id])).rows));}
console.log('WORKOUTS', JSON.stringify((await db.query('select id,title,name_ar,level,duration_minutes,is_template,created_by,archived_at from api.workouts where coach_id=$1',[coach])).rows.slice(0,6)));
const w=(await db.query('select id from api.workouts where coach_id=$1 limit 1',[coach])).rows[0];
if(w){console.log('EXERCISES', JSON.stringify((await db.query('select * from api.workout_exercises where workout_id=$1 order by position_index',[w.id])).rows.slice(0,4)));}
console.log('CHAT', JSON.stringify((await db.query('select id,client_id,coach_id,sender_id,body,created_at from api.chat_messages where coach_id=$1 order by created_at desc limit 3',[coach])).rows));
await db.end();
