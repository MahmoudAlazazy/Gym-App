const { Client } = require('pg');
const jwt = require('jsonwebtoken');
const fs = require('fs');
const secrets = Object.fromEntries(fs.readFileSync('/tmp/prodsecrets.txt','utf8').trim().split('\n').map(l=>l.split('|')));
const url = secrets.DATABASE_URL.replace(/[?&]sslmode=[^&]*/g, '');
const API = 'https://fitclub-api-9nnt.onrender.com';
const COACH = '64a91d2f-8368-4f35-a91e-653910d78c7f';
const CLIENT = '2f301048-81c5-469c-ade4-7f20fbedc680';

(async () => {
  const c = new Client({ connectionString: url, ssl: { rejectUnauthorized: false } });
  await c.connect();
  const u = await c.query('select id, full_name, token_version from api.users where id = $1', [COACH]);
  console.log('coach user:', JSON.stringify(u.rows));
  const tok = jwt.sign({ sub: COACH, typ: 'access', iss: 'fitclub-api', tv: Number(u.rows[0].token_version) }, secrets.JWT_SECRET, { expiresIn: '2h' });
  const foods = await c.query(`select id, name, name_ar, kcal from api.foods where name ilike any(array['%egg%','%oats%','%chicken breast%','%rice%','%tuna%','%yogurt%','%banana%','%bread%']) order by name limit 40`);
  console.log('foods:', foods.rows.map(f => `${f.name}|${f.name_ar}`).join(' ; ').slice(0, 800));
  await c.end();
  fs.writeFileSync('/tmp/coach_tok.txt', tok);
})().catch(e => { console.error('ERR', e.message); process.exit(1); });
