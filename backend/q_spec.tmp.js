const fs=require('fs');const {Client}=require('pg');
const url=fs.readFileSync('/tmp/prodsecrets.txt','utf8').split('\n').find(l=>l.startsWith('DATABASE_URL|')).slice(13).trim().replace(/[?&]sslmode=[^&]*/g,'');
(async()=>{const c=new Client({connectionString:url,ssl:{rejectUnauthorized:false}});await c.connect();
const cols=await c.query(`select column_name from information_schema.columns where table_schema='api' and table_name='coaches' order by ordinal_position`);
console.log('COLS:',cols.rows.map(r=>r.column_name).join(', '));
const r=await c.query(`select specialty, count(*)::int n from api.coaches group by specialty order by n desc`);
console.log('SPECIALTIES:',JSON.stringify(r.rows));
await c.end();})().catch(e=>{console.error('ERR',e.message);process.exit(1)});
