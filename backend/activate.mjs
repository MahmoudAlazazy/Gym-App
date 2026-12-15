import pg from 'pg';
import fs from 'fs';
const env = Object.fromEntries(fs.readFileSync('.env','utf8').split('\n').filter(l=>l.includes('=')&&!l.trim().startsWith('#')).map(l=>{const i=l.indexOf('=');return [l.slice(0,i).trim(), l.slice(i+1).trim().replace(/^["']|["']$/g,'')];}));
const url = new URL(env.DATABASE_URL); url.searchParams.set('sslmode','no-verify');
const c = new pg.Client({connectionString: url.toString()}); await c.connect();

const CLIENT = '2f301048-81c5-469c-ade4-7f20fbedc680'; // mahmoudazazy2002@gmail.com
const COACH  = '64a91d2f-8368-4f35-a91e-653910d78c7f'; // Ahmed Shawky (demo coach)
const PLAN   = 'fb6f4c7f-c89b-4788-80bf-e18e72c7e2fb'; // his "3 Months" tier

const before = await c.query(`select id, status, current_period_end from api.subscriptions where client_id = $1`, [CLIENT]);
console.log('before:', JSON.stringify(before.rows));

const plan = await c.query(`select id, coach_id, name, interval_months, price_cents from api.plans where id = $1 and is_active`, [PLAN]);
console.log('plan:', JSON.stringify(plan.rows));
if (!plan.rows[0] || plan.rows[0].coach_id !== COACH) throw new Error('plan/coach mismatch');

await c.query('begin');
const ins = await c.query(
  `insert into api.subscriptions (client_id, coach_id, plan_id, status, started_at, current_period_end, review_note, reviewed_at)
   values ($1,$2,$3,'active', now(), now() + interval '3 months', 'Activated for the owner''s own testing', now())
   returning id, status, started_at, current_period_end`,
  [CLIENT, COACH, PLAN]);
console.log('created:', JSON.stringify(ins.rows));

// one message from the coach, so the thread he opens is a real conversation
const msg = await c.query(
  `insert into api.chat_messages (client_id, coach_id, sender_id, body)
   values ($1,$2,$3,$4) returning id, created_at`,
  [CLIENT, COACH, COACH, 'Welcome aboard. Send me your first check-in whenever you are ready and I will set your week.']);
console.log('message:', JSON.stringify(msg.rows));
await c.query('commit');

const after = await c.query(
  `select s.id, s.status, s.started_at, s.current_period_end, p.name as plan, u.full_name as coach
     from api.subscriptions s join api.plans p on p.id = s.plan_id join api.users u on u.id = s.coach_id
    where s.client_id = $1 order by s.created_at desc`, [CLIENT]);
console.log('after:', JSON.stringify(after.rows));
await c.end();
