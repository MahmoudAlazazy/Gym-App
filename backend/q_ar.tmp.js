const fs=require('fs');const {Client}=require('pg');
const url=fs.readFileSync('/tmp/prodsecrets.txt','utf8').split('\n').find(l=>l.startsWith('DATABASE_URL|')).slice(13).trim().replace(/[?&]sslmode=[^&]*/g,'');
const programs = {
  'Strength Foundation — 4 Weeks': 'أساسيات القوة — 4 أسابيع',
  'Strength & Muscle Program - 4 weeks': 'برنامج القوة والعضلات — 4 أسابيع',
  'Lean start': 'بداية التنشيف',
};
const workouts = {
  'Upper Body — Strength': 'الجزء العلوي — قوة',
  'Lower Body — Squat Focus': 'الجزء السفلي — تركيز على السكوات',
  'Pull — Back & Biceps': 'سحب — ظهر وبايسبس',
  'Shoulders & Arms': 'أكتاف وذراعين',
  'Strength & Muscle A': 'قوة وعضلات أ',
  'Strength & Muscle B': 'قوة وعضلات ب',
  'Strength & Muscle C': 'قوة وعضلات ج',
  'PUSH DAY': 'يوم الدفع',
  'Push day A': 'يوم الدفع أ',
  'Push Day — prescribed loads': 'يوم الدفع — أوزان محددة',
};
(async()=>{const c=new Client({connectionString:url,ssl:{rejectUnauthorized:false}});await c.connect();
await c.query(`alter table api.training_programs add column if not exists title_ar text`);
await c.query(`alter table api.workouts add column if not exists name_ar text`);
await c.query(`alter table api.program_days add column if not exists label_ar text`);
console.log('columns ok');
for (const [en,ar] of Object.entries(programs)) {
  const r=await c.query(`update api.training_programs set title_ar=$2 where title=$1`,[en,ar]);
  console.log('program',en,'->',r.rowCount);
}
for (const [en,ar] of Object.entries(workouts)) {
  const r=await c.query(`update api.workouts set name_ar=$2 where title=$1`,[en,ar]);
  console.log('workout',en,'->',r.rowCount);
}
// A day's label follows its workout when the coach did not name the day himself.
const d=await c.query(`update api.program_days d set label_ar = w.name_ar
  from api.workouts w where w.id = d.workout_id and w.name_ar is not null and d.label_ar is null`);
console.log('day labels from workouts:',d.rowCount);
const left=await c.query(`select count(*)::int n from api.program_days where label_ar is null`);
console.log('days still without label_ar:',left.rows[0].n);
const l=await c.query(`select distinct label from api.program_days where label_ar is null limit 10`);
console.log('their labels:',JSON.stringify(l.rows));
await c.end();})().catch(e=>{console.error('ERR',e.message);process.exit(1)});
