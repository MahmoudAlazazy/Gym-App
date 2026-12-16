const fs=require('fs');const {Client}=require('pg');
const url=fs.readFileSync('/tmp/prodsecrets.txt','utf8').split('\n').find(l=>l.startsWith('DATABASE_URL|')).slice(13).trim().replace(/[?&]sslmode=[^&]*/g,'');
(async()=>{const c=new Client({connectionString:url,ssl:{rejectUnauthorized:false}});await c.connect();
const r=await c.query(`update api.program_days set label_ar='كارديو' where label='Cardio' and label_ar is null`);
console.log('cardio days:',r.rowCount);
const chk=await c.query(`select count(*)::int n from api.program_days where label_ar is null`);
console.log('remaining:',chk.rows[0].n);
await c.end();})().catch(e=>{console.error('ERR',e.message);process.exit(1)});
