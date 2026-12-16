import fs from 'node:fs';
import pg from 'pg';
const raw=fs.readFileSync('/tmp/prodsecrets.txt','utf8').trim().split('\n');
const db=raw.find(l=>l.startsWith('DATABASE_URL|')).slice(13);
const rows=JSON.parse(fs.readFileSync('/tmp/renamed.json','utf8')).rows.filter(r=>r.before!==r.after);
const esc=s=>"'"+String(s).replace(/'/g,"''")+"'";

// 1. the revert file first, so the old text exists on disk before anything moves
const revert = ['-- Arabic exercise names: the values before the 2026-12-16 rewrite.',
  '-- One UPDATE per row, restoring name_ar exactly as it was. Nothing else is touched.',
  'begin;'];
for (const r of rows) revert.push(`update api.exercise_catalogue set name_ar = ${esc(r.before)} where id = ${esc(r.id)};`);
revert.push('commit;');
fs.writeFileSync('/tmp/Gym-App/catalogue/revert-arabic-names-2026-12-16.sql', revert.join('\n')+'\n');
fs.writeFileSync('/tmp/arabic-names-before.json', JSON.stringify(rows.map(r=>({id:r.id,name:r.en,before:r.before,after:r.after})), null, 1));

const c=new pg.Client({connectionString: db.replace(/sslmode=(require|prefer|verify-ca)/g,'sslmode=no-verify'), ssl:{rejectUnauthorized:false}});
await c.connect();
const EXPECTED = 8630;
await c.query('begin');
try {
  const before=(await c.query('select count(*)::int n from api.exercise_catalogue')).rows[0].n;
  const ids=rows.map(r=>r.id);
  const present=(await c.query('select count(*)::int n from api.exercise_catalogue where id = any($1)', [ids])).rows[0].n;
  if (present !== ids.length) throw new Error(`guard: ${ids.length-present} ids in the update set are not in the table`);
  let updated=0;
  for (const r of rows) {
    const res=await c.query('update api.exercise_catalogue set name_ar=$1 where id=$2 and name_ar is distinct from $1', [r.after, r.id]);
    updated+=res.rowCount;
  }
  const after=(await c.query('select count(*)::int n from api.exercise_catalogue')).rows[0].n;
  const visible=(await c.query('select count(*)::int n from api.exercise_catalogue where is_visible is not false')).rows[0].n;
  if (after !== EXPECTED) throw new Error(`guard: total is ${after}, expected ${EXPECTED}`);
  if (after !== before) throw new Error(`guard: total moved ${before} -> ${after}`);
  await c.query('commit');
  console.log(JSON.stringify({committed:true, before, after, visible, updated, attempted: rows.length}));
} catch (e) {
  await c.query('rollback');
  console.log(JSON.stringify({committed:false, error: String(e.message)}));
}
await c.end();
