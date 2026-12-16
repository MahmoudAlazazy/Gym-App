const fs=require('fs');const {Client}=require('pg');
const url=fs.readFileSync('/tmp/prodsecrets.txt','utf8').split('\n').find(l=>l.startsWith('DATABASE_URL|')).slice(13).trim().replace(/[?&]sslmode=[^&]*/g,'');
(async()=>{const c=new Client({connectionString:url,ssl:{rejectUnauthorized:false}});await c.connect();
const r=await c.query(`select name, features, features_ar from api.plans where name in ('Monthly','3 Months','Premium','Audit tier')`);
console.log(JSON.stringify(r.rows,null,1));
await c.end();})().catch(e=>{console.error('ERR',e.message);process.exit(1)});
