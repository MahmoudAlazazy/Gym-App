const {Client}=require('pg');
(async()=>{
 const cs=require('fs').readFileSync('/tmp/prodsecrets.txt','utf8').trim().split('\n').find(l=>l.startsWith('DATABASE_URL|')).split('|')[1].replace(/\?.*$/,'');
 const c=new Client({connectionString:cs,ssl:{rejectUnauthorized:false}});
 await c.connect();
 const p=await c.query(`select count(*)::int n, coalesce(sum(amount_cents),0)::int total from api.payments p join api.subscriptions s on s.id=p.subscription_id where s.coach_id=$1`,['4777b2e3-4624-4df5-b7ef-b07fbfd5b331']);
 const pl=await c.query(`select count(*)::int n from api.plans where coach_id=$1`,['4777b2e3-4624-4df5-b7ef-b07fbfd5b331']);
 const al=await c.query(`select count(*)::int n from api.payments`);
 console.log('coach payments:',JSON.stringify(p.rows[0]),'plans:',pl.rows[0].n,'all payments:',al.rows[0].n);
 await c.end();
})().catch(e=>{console.error(e.message);process.exit(1)});
