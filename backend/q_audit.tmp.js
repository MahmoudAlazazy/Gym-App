const {Client}=require('pg');
(async()=>{
 const cs=require('fs').readFileSync('/tmp/prodsecrets.txt','utf8').trim().split('\n').find(l=>l.startsWith('DATABASE_URL|')).split('|')[1].replace(/\?.*$/,'');
 const c=new Client({connectionString:cs,ssl:{rejectUnauthorized:false}}); await c.connect();
 const one=async(q)=> (await c.query(q)).rows[0];
 console.log('users', JSON.stringify(await one("select count(*)::int total, count(*) filter (where role='client')::int clients, count(*) filter (where role='coach')::int coaches, count(*) filter (where status='suspended')::int suspended from api.users where deleted_at is null")));
 console.log('subs', JSON.stringify(await one("select count(*)::int total, count(*) filter (where status='active')::int active, count(*) filter (where status='pending')::int pending from api.subscriptions")));
 console.log('receipts', JSON.stringify(await one("select count(*) filter (where status='pending')::int pending, count(*)::int total from api.receipts")));
 console.log('apps', JSON.stringify(await one("select count(*) filter (where status='pending')::int pending from api.coach_applications")));
 console.log('payments', JSON.stringify(await one("select count(*)::int total, coalesce(sum(amount_cents) filter (where status='paid'),0)::int paid_sum, coalesce(sum(amount_cents) filter (where status='paid' and created_at >= date_trunc('month', now())),0)::int this_month from api.payments")));
 console.log('coaches_clients', JSON.stringify(await one("select count(distinct s.client_id)::int n from api.subscriptions s join api.users u on u.id=s.client_id where s.status='active' and u.deleted_at is null")));
 await c.end();
})().catch(e=>{console.error(e.message);process.exit(1)});
