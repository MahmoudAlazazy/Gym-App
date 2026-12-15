import pg from 'pg'; import fs from 'fs';
const env=Object.fromEntries(fs.readFileSync('.env','utf8').split('\n').filter(l=>l.includes('=')&&!l.trim().startsWith('#')).map(l=>{const i=l.indexOf('=');return [l.slice(0,i).trim(), l.slice(i+1).trim().replace(/^["']|["']$/g,'')];}));
const url=new URL(env.DATABASE_URL); url.searchParams.set('sslmode','no-verify');
const c=new pg.Client({connectionString:url.toString()}); await c.connect();
const r=await c.query(`select u.id, u.email, u.full_name, u.role, u.status,
  (select count(*)::int from api.subscriptions s where s.client_id=u.id) as subs
  from api.users u where u.email = 'trial@fitclub-demo.test'`);
console.log(JSON.stringify(r.rows));
await c.end();
