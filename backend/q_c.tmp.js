const fs=require('fs');const {Client}=require('pg');
const url=fs.readFileSync('/tmp/prodsecrets.txt','utf8').split('\n').find(l=>l.startsWith('DATABASE_URL|')).slice(13).trim().replace(/[?&]sslmode=[^&]*/g,'');
(async()=>{const c=new Client({connectionString:url,ssl:{rejectUnauthorized:false}});await c.connect();
const r=await c.query(`select c.specialty, c.city, c.headline, c.specialities, u.full_name from api.coaches c join api.users u on u.id=c.user_id where u.id='64a91d2f-8368-4f35-a91e-653910d78c7f'`);
console.log(JSON.stringify(r.rows,null,1));
await c.end();})().catch(e=>{console.error('ERR',e.message);process.exit(1)});
