import { readFileSync } from 'node:fs';
import pg from 'pg';
const url = readFileSync('/tmp/dburl.txt','utf8').trim().split('?')[0];
const c = new pg.Client({connectionString: url, ssl: {rejectUnauthorized:false}});
await c.connect();
const sql = readFileSync('migrations/050_egyptian_food.sql','utf8');
await c.query(sql);
const r = await c.query(`select count(*)::int n from api.foods where source='egypt'`);
console.log('egyptian rows:', r.rows[0].n);
const s = await c.query(`select name_ar, portion_label, portion_grams, kcal, protein_g, carbs_g, fat_g
  from api.foods where source='egypt' order by name_ar limit 6`);
console.log(s.rows.map(x=>`${x.name_ar} | ${x.portion_label} ${x.portion_grams}جم | ${x.kcal} kcal /100g`).join('\n'));
await c.end();
