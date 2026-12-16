const jwt=require('jsonwebtoken'); const fs=require('fs'); const {Client}=require('pg');
(async()=>{
 const cs=fs.readFileSync('/tmp/prodsecrets.txt','utf8').trim().split('\n').find(l=>l.startsWith('DATABASE_URL|')).split('|')[1].replace(/\?.*$/,'');
 const secret=fs.readFileSync('/tmp/prodsecrets.txt','utf8').trim().split('\n').find(l=>l.startsWith('JWT_SECRET|')).split('|')[1];
 const c=new Client({connectionString:cs,ssl:{rejectUnauthorized:false}}); await c.connect();
 const r=await c.query("select id,email,role,token_version from api.users where id='bc467a46-a5fa-4983-b5db-a838fbfa53f4'");
 const u=r.rows[0];
 const tok=jwt.sign({sub:u.id,role:u.role,email:u.email,typ:'access',tv:u.token_version},secret,{expiresIn:'12h'});
 fs.writeFileSync('/tmp/admin_tok.txt',tok);
 console.log('tv',u.token_version,'len',tok.length);
 await c.end();
})().catch(e=>{console.error(e.message);process.exit(1)});
