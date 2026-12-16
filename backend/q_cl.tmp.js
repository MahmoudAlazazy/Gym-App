const {Client}=require('pg');
(async()=>{
 const cs=require('fs').readFileSync('/tmp/prodsecrets.txt','utf8').trim().split('\n').find(l=>l.startsWith('DATABASE_URL|')).split('|')[1].replace(/\?.*$/,'');
 const c=new Client({connectionString:cs,ssl:{rejectUnauthorized:false}});
 await c.connect();
 const r=await c.query(`select u.id, u.full_name, u.email, u.deleted_at, s.status
   from api.subscriptions s join api.users u on u.id = s.client_id
   where s.coach_id = $1 order by u.full_name`,['4777b2e3-4624-4df5-b7ef-b07fbfd5b331']);
 console.log(JSON.stringify(r.rows,null,1));
 await c.end();
})().catch(e=>{console.error(e.message);process.exit(1)});
