import pg from 'pg';
import fs from 'fs';
const env = Object.fromEntries(fs.readFileSync('.env','utf8').split('\n').filter(l=>l.includes('=')&&!l.trim().startsWith('#')).map(l=>{const i=l.indexOf('=');return [l.slice(0,i).trim(), l.slice(i+1).trim().replace(/^["']|["']$/g,'')];}));
const url = new URL(env.DATABASE_URL); url.searchParams.set('sslmode','no-verify');
const c = new pg.Client({connectionString: url.toString()}); await c.connect();
const r = await c.query(`select id, full_name, email, phone, status, created_at, updated_at, email_verified_at
  from api.users where full_name ilike '%mahmoud%' or full_name ilike '%3za%' order by created_at desc`);
for (const row of r.rows) console.log(JSON.stringify(row));
console.log('--- the coach on the active sub of e75b566c ---');
const c2 = await c.query(`select id, full_name, email, role from api.users where id = 'a85e6daf-a25c-4570-a619-47d3e9f3abf6'`);
console.log(JSON.stringify(c2.rows));
await c.end();
