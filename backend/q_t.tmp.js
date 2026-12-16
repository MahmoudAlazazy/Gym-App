const {Client}=require('pg');
(async()=>{
 const cs=require('fs').readFileSync('/tmp/prodsecrets.txt','utf8').trim().split('\n').find(l=>l.startsWith('DATABASE_URL|')).split('|')[1].replace(/\?.*$/,'');
 const c=new Client({connectionString:cs,ssl:{rejectUnauthorized:false}}); await c.connect();
 const p=await c.query("select count(*)::int total, coalesce(sum(amount_cents) filter (where status='paid'),0)::int paid, coalesce(sum(amount_cents) filter (where status='paid' and created_at >= date_trunc('month', now())),0)::int thismonth from api.payments");
 console.log('payments',JSON.stringify(p.rows[0]));
 const subs=await c.query("select status, count(*)::int n from api.subscriptions group by 1");
 console.log('subs by status',JSON.stringify(subs.rows));
 await c.end();
})().catch(e=>{console.error(e.message);process.exit(1)});
