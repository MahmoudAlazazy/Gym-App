const fs=require('fs');
const {Client}=require('pg');
const raw=fs.readFileSync('/tmp/prodsecrets.txt','utf8');
const url=raw.split('\n').find(l=>l.startsWith('DATABASE_URL|')).slice('DATABASE_URL|'.length).trim().replace(/[?&]sslmode=[^&]*/g,'');
(async()=>{
  const c=new Client({connectionString:url,ssl:{rejectUnauthorized:false}});
  await c.connect();
  const cols=await c.query(`select column_name,data_type from information_schema.columns where table_schema='api' and table_name='workouts' order by ordinal_position`);
  console.log('COLUMNS:',cols.rows.map(r=>r.column_name+':'+r.data_type).join(', '));
  const n=await c.query(`select count(*)::int n from api.workouts`);
  console.log('COUNT:',n.rows[0].n);
  const rows=await c.query(`select id,title from api.workouts order by title`);
  console.log(JSON.stringify(rows.rows,null,0).slice(0,3000));
  await c.end();
})().catch(e=>{console.error('ERR',e.message);process.exit(1)});
