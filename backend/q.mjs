import { readFileSync } from 'node:fs';
import pg from 'pg';
const url = readFileSync('/tmp/dburl.txt','utf8').trim().split('?')[0];
const c = new pg.Client({connectionString: url, ssl: {rejectUnauthorized:false}});
await c.connect();
const r = await c.query(`select count(*)::int n, count(*) filter (where name_ar is not null)::int with_ar from api.foods`);
console.log(JSON.stringify(r.rows));
const k = await c.query(`select id, name, name_ar, kcal, protein_g, carbs_g, fat_g from api.foods
  where name ilike any(array['%fava%','%falafel%','%lentil%','%rice, white%','%pasta, cooked%','%okra%','%jute%','%eggplant%','%zucchini%','%tomato%','%cucumber%','%onion, raw%','%potato%','%chicken, broilers or fryers, breast%','%beef, ground%','%tilapia%','%egg, whole%','%cottage%','%milk, whole%','%yogurt, plain%','%pita%','%tahini%','%dates%','%grapes%','%watermelon%','%bananas%','%oranges%','%mangos%','%olive, salad%','%ghee%','%honey%','%peanuts, all types%','%chickpeas%','%semolina%'])
  order by name limit 120`);
console.log(k.rows.map(x=>`${x.name} | ${x.kcal}|${x.protein_g}|${x.carbs_g}|${x.fat_g}`).join('\n'));
await c.end();
