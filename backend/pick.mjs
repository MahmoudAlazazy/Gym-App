import { readFileSync } from 'node:fs';
import pg from 'pg';
const url = readFileSync('/tmp/dburl.txt','utf8').trim().split('?')[0];
const c = new pg.Client({connectionString: url, ssl: {rejectUnauthorized:false}});
await c.connect();
const keys = [
 ['فول مدمس','Broadbeans (fava beans), mature seeds, cooked, boiled, without salt'],
 ['طعمية','Falafel, home-prepared'],
 ['عدس','Lentils, mature seeds, cooked, boiled, without salt'],
 ['رز أبيض','Rice, white, long-grain, regular, enriched, cooked'],
 ['مكرونة','Pasta, cooked, enriched, without added salt'],
 ['بامية','Okra, raw'],
 ['ملوخية','Jute, potherb, raw'],
 ['باذنجان','Eggplant, raw'],
 ['كوسة','Squash, summer, zucchini, includes skin, raw'],
 ['طماطم','Tomatoes, red, ripe, raw, year round average'],
 ['خيار','Cucumber, with peel, raw'],
 ['بصل','Onions, raw'],
 ['بطاطس','Potatoes, boiled, cooked without skin, flesh, without salt'],
 ['صدور فراخ','Chicken, broilers or fryers, breast, meat only, cooked, roasted'],
 ['لحمة مفرومة','Beef, ground, 85% lean meat / 15% fat, patty, cooked, pan-broiled'],
 ['سمك بلطي','Fish, tilapia, cooked, dry heat'],
 ['بيض','Egg, whole, cooked, hard-boiled'],
 ['جبنة قريش','Cheese, cottage, lowfat, 2% milkfat'],
 ['لبن','Milk, whole, 3.25% milkfat, with added vitamin D'],
 ['زبادي','Yogurt, plain, whole milk'],
 ['عيش بلدي','Bread, pita, whole-wheat'],
 ['طحينة','Seeds, sesame butter, tahini, from roasted and toasted kernels'],
 ['تمر','Dates, medjool'],
 ['عنب','Grapes, red or green (European type, such as Thompson seedless), raw'],
 ['بطيخ','Watermelon, raw'],
 ['موز','Bananas, raw'],
 ['برتقال','Oranges, raw, all commercial varieties'],
 ['مانجو','Mangos, raw'],
 ['زيت زيتون','Oil, olive, salad or cooking'],
 ['سمنة','Butter, Clarified butter (ghee)'],
 ['عسل','Honey'],
 ['فول سوداني','Peanuts, all types, dry-roasted, without salt'],
 ['حمص','Chickpeas (garbanzo beans, bengal gram), mature seeds, cooked, boiled, without salt'],
];
for (const [ar, en] of keys) {
  const r = await c.query(`select id, name, kcal, protein_g, carbs_g, fat_g from api.foods where name = $1 limit 1`, [en]);
  if (r.rows.length) {
    const x = r.rows[0];
    console.log(`OK\t${ar}\t${x.id}\t${x.kcal}\t${x.protein_g}\t${x.carbs_g}\t${x.fat_g}`);
  } else {
    const s = await c.query(`select id, name, kcal from api.foods where name ilike $1 order by length(name) limit 1`, [`%${en.split(',')[0]}%`]);
    console.log(`MISS\t${ar}\t${s.rows[0]?.name ?? '-'}\t${s.rows[0]?.id ?? '-'}`);
  }
}
await c.end();
