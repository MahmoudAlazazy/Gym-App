import { readFileSync } from 'node:fs';
import pg from 'pg';
const url = readFileSync('/tmp/dburl.txt','utf8').trim().split('?')[0];
const c = new pg.Client({connectionString: url, ssl: {rejectUnauthorized:false}});
await c.connect();
await c.query(readFileSync('migrations/052_egyptian_food_more.sql','utf8'));
const r = await c.query(`select count(*)::int n from api.foods where source='egypt'`);
console.log('egyptian rows now:', r.rows[0].n);
await c.end();
