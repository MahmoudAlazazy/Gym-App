const {Client}=require('pg');
(async()=>{
 const cs=require('fs').readFileSync('/tmp/prodsecrets.txt','utf8').trim().split('\n').find(l=>l.startsWith('DATABASE_URL|')).split('|')[1].replace(/\?.*$/,'');
 const c=new Client({connectionString:cs,ssl:{rejectUnauthorized:false}});
 await c.connect();
 await c.query('begin');
 try{
  const r=await c.query(`insert into api.coach_applications
     (coach_id, full_name, email, phone, date_of_birth, country, specialities, years_experience, certifications, bio, verification_url, submitted_at)
   values ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11, now()) returning status, submitted_at`,
   ['64a91d2f-8368-4f35-a91e-653910d78c7f','Dry Run','dry@run.test','01000000000','1990-01-01','EG',['strength'],3,null,'x','https://x.test/c.pdf']);
  console.log('insert ok:',JSON.stringify(r.rows));
 }catch(e){console.log('insert FAILED:',e.message)}
 await c.query('rollback');
 const after=await c.query("select count(*)::int n from api.coach_applications");
 console.log('rows after rollback:',after.rows[0].n);
 await c.end();
})().catch(e=>{console.error(e.message);process.exit(1)});
