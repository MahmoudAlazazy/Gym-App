import pg from 'pg';
import fs from 'fs';
const env = Object.fromEntries(fs.readFileSync('.env','utf8').split('\n').filter(l=>l.includes('=')&&!l.trim().startsWith('#')).map(l=>{const i=l.indexOf('=');return [l.slice(0,i).trim(), l.slice(i+1).trim().replace(/^["']|["']$/g,'')];}));
const url = new URL(env.DATABASE_URL);
url.searchParams.set('sslmode','no-verify');
const c = new pg.Client({connectionString: url.toString()});
await c.connect();
const cols = await c.query(`select column_name from information_schema.columns where table_schema='api' and table_name='users' order by ordinal_position`);
console.log('users columns:', cols.rows.map(r=>r.column_name).join(','));
const r = await c.query(`
  select u.id, u.full_name, u.role, u.created_at,
         (select string_agg(s.status || ' | end=' || coalesce(s.current_period_end::text,'null') || ' | coach=' || s.coach_id || ' | plan=' || s.plan_id, ' ;; ')
            from api.subscriptions s where s.client_id = u.id) as subs
  from api.users u
  where u.role = 'client'
  order by u.created_at desc limit 15`);
for (const row of r.rows) console.log(JSON.stringify(row));
await c.end();
