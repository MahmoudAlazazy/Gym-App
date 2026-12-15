import pg from 'pg';
import fs from 'fs';
const env = Object.fromEntries(fs.readFileSync('.env','utf8').split('\n').filter(l=>l.includes('=')&&!l.trim().startsWith('#')).map(l=>{const i=l.indexOf('=');return [l.slice(0,i).trim(), l.slice(i+1).trim().replace(/^["']|["']$/g,'')];}));
const url = new URL(env.DATABASE_URL); url.searchParams.set('sslmode','no-verify');
const c = new pg.Client({connectionString: url.toString()}); await c.connect();
const CLIENT = '2f301048-81c5-469c-ade4-7f20fbedc680';
// exactly what myCoachId() runs
const r = await c.query(`select coach_id from api.subscriptions where client_id = $1 and status = 'active' and (current_period_end is null or current_period_end > now()) order by created_at desc limit 1`, [CLIENT]);
console.log('myCoachId ->', JSON.stringify(r.rows));
// what the chat thread holds for him
const m = await c.query(`select count(*)::int as n from api.chat_messages where client_id = $1`, [CLIENT]);
console.log('his messages:', JSON.stringify(m.rows));
await c.end();
