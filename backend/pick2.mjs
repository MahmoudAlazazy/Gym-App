import { readFileSync } from 'node:fs';
import pg from 'pg';
const url = readFileSync('/tmp/dburl.txt','utf8').trim().split('?')[0];
const c = new pg.Client({connectionString: url, ssl: {rejectUnauthorized:false}});
await c.connect();
const keys = [
 ['فاصوليا بيضاء','Beans, white, mature seeds, cooked, boiled, without salt','طبق','200','legumes'],
 ['لوبيا','Cowpeas, common (blackeyes, crowder, southern), mature seeds, cooked, boiled, without salt','طبق','200','legumes'],
 ['سبانخ','Spinach, raw','كوباية','180','vegetables'],
 ['قرنبيط','Cauliflower, raw','كوباية','150','vegetables'],
 ['جزر','Carrots, raw','كوباية','150','vegetables'],
 ['فلفل أخضر','Peppers, sweet, green, raw','كوباية','150','vegetables'],
 ['ثوم','Garlic, raw','فص','3','vegetables'],
 ['ليمون','Lemons, raw, without peel','حبة','60','fruits'],
 ['جوافة','Guavas, common, raw','حبة','100','fruits'],
 ['رمان','Pomegranates, raw','حبة','150','fruits'],
 ['تين','Figs, raw','حبة','50','fruits'],
 ['مشمش','Apricots, raw','حبة','35','fruits'],
 ['فراولة','Strawberries, raw','كوباية','150','fruits'],
 ['بسلة','Peas, green, cooked, boiled, drained, without salt','كوباية','160','vegetables'],
 ['عسل أسود','Molasses','معلقة','20','other'],
 ['سميد','Semolina, unenriched','كوباية','160','carbs'],
 ['برغل','Bulgur, cooked','كوباية','180','carbs'],
 ['كبدة','Beef, liver, cooked, braised','طبق','150','meat'],
 ['وراك فراخ','Chicken, broilers or fryers, thigh, meat only, cooked, roasted','فخدة','110','poultry'],
 ['سردين','Fish, sardine, Atlantic, canned in oil, drained solids with bone','علبة','90','fish'],
 ['تونة','Fish, tuna, light, canned in water, drained solids','علبة','120','fish'],
];
const out=[];
for (const [ar, en, plabel, pgrams, ftype] of keys) {
  const r = await c.query(`select id, name, kcal from api.foods where name = $1 limit 1`, [en]);
  if (r.rows.length) out.push({ar, en, plabel, pgrams, ftype, ok:true, kcal:r.rows[0].kcal});
  else out.push({ar, en, plabel, pgrams, ftype, ok:false});
}
console.log(JSON.stringify(out));
await c.end();
