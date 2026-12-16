const fs=require('fs');const {Client}=require('pg');
const url=fs.readFileSync('/tmp/prodsecrets.txt','utf8').split('\n').find(l=>l.startsWith('DATABASE_URL|')).slice(13).trim().replace(/[?&]sslmode=[^&]*/g,'');
(async()=>{const c=new Client({connectionString:url,ssl:{rejectUnauthorized:false}});await c.connect();
for (const t of ['training_programs','program_days','exercise_catalogue','exercise_taxonomy']) {
  const cols=await c.query(`select column_name from information_schema.columns where table_schema='api' and table_name=$1 order by ordinal_position`,[t]);
  const n=await c.query(`select count(*)::int n from api.${t}`);
  console.log('==',t,n.rows[0].n,'cols:',cols.rows.map(r=>r.column_name).join(','));
}
const p=await c.query(`select id,title from api.training_programs limit 12`);
console.log('PROGRAMS:',JSON.stringify(p.rows));
const ec=await c.query(`select name from api.exercise_catalogue limit 5`);
console.log('CAT SAMPLE:',JSON.stringify(ec.rows));
await c.end();})().catch(e=>{console.error('ERR',e.message);process.exit(1)});
