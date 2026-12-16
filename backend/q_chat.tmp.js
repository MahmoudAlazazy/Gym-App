const fs=require('fs');const {Client}=require('pg');
const url=fs.readFileSync('/tmp/prodsecrets.txt','utf8').split('\n').find(l=>l.startsWith('DATABASE_URL|')).slice(13).trim().replace(/[?&]sslmode=[^&]*/g,'');
(async()=>{const c=new Client({connectionString:url,ssl:{rejectUnauthorized:false}});await c.connect();
const r=await c.query(`select id, sender_id, left(body,60) as body, attachment_type, created_at from api.chat_messages order by created_at desc limit 8`);
console.log(JSON.stringify(r.rows,null,1));
const trg=await c.query(`select tgname from pg_trigger where not tgisinternal and tgrelid='api.chat_messages'::regclass`).catch(e=>({rows:[]}));
console.log('triggers:',JSON.stringify(trg.rows));
await c.end();})().catch(e=>{console.error('ERR',e.message);process.exit(1)});
