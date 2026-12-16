const fs=require('fs');const {Client}=require('pg');
const url=fs.readFileSync('/tmp/prodsecrets.txt','utf8').split('\n').find(l=>l.startsWith('DATABASE_URL|')).slice(13).trim().replace(/[?&]sslmode=[^&]*/g,'');
(async()=>{const c=new Client({connectionString:url,ssl:{rejectUnauthorized:false}});await c.connect();
const t=await c.query(`select table_name, column_name from information_schema.columns where table_schema='api' and column_name like '%avatar%' order by table_name`);
console.log('AVATAR COLS:',JSON.stringify(t.rows));
const r=await c.query(`select count(*)::int total, count(*) filter (where u.avatar_url is not null and u.avatar_url<>'')::int with_photo from api.coaches c join api.users u on u.id=c.user_id`).catch(e=>({rows:[{err:e.message}]}));
console.log('COACH PHOTOS:',JSON.stringify(r.rows[0]));
await c.end();})().catch(e=>{console.error('ERR',e.message);process.exit(1)});
