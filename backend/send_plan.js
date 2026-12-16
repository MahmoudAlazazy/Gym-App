const fs = require('fs');
const API = 'https://fitclub-api-9nnt.onrender.com';
const COACH = fs.readFileSync('/tmp/coach_tok.txt','utf8').trim();
const CLIENT = '2f301048-81c5-469c-ade4-7f20fbedc680';

const meals = [
  { name: 'الفطار', note: 'قبل التمرين بساعة', items: [
    { name: 'شوفان', amount_g: 60 },
    { name: 'بيض مسلوق', amount_g: 150 },
    { name: 'موز', amount_g: 120 },
  ]},
  { name: 'الغدا', note: 'بعد التمرين', items: [
    { name: 'صدور فراخ مشوية', amount_g: 200 },
    { name: 'رز أبيض مسلوق', amount_g: 150 },
    { name: 'سلطة خضرا', amount_g: 150 },
  ]},
  { name: 'سناك', items: [
    { name: 'زبادي يوناني', amount_g: 170 },
    { name: 'لوز', amount_g: 20 },
  ]},
  { name: 'العشا', note: 'قبل النوم', items: [
    { name: 'تونة في ماء', amount_g: 120 },
    { name: 'عيش بلدي', amount_g: 80 },
  ]},
];

async function call(method, path, body, token) {
  const r = await fetch(API + path, {
    method,
    headers: { Authorization: `Bearer ${token}`, 'Content-Type': 'application/json' },
    body: body ? JSON.stringify(body) : undefined,
  });
  const text = await r.text();
  let json; try { json = JSON.parse(text); } catch { json = text; }
  return { status: r.status, json };
}

(async () => {
  const created = await call('POST', '/api/v1/coach/nutrition-plans', {
    client_id: CLIENT, title: 'خطة التغذية — أسبوع التضخيم',
    note: '٤ وجبات في اليوم. اشرب ٣ لتر مية. لو حسيت بجوع زود السلطة.',
  }, COACH);
  console.log('create:', created.status, JSON.stringify(created.json).slice(0, 300));
  const id = created.json?.data?.plan?.id || created.json?.data?.id;
  if (!id) return;
  const put = await call('PUT', `/api/v1/coach/nutrition-plans/${id}`, { meals }, COACH);
  console.log('put:', put.status, JSON.stringify(put.json).slice(0, 400));
  const sent = await call('POST', `/api/v1/coach/nutrition-plans/${id}/send`, {}, COACH);
  console.log('send:', sent.status, JSON.stringify(sent.json).slice(0, 300));
  fs.writeFileSync('/tmp/plan_id.txt', id);
})().catch(e => { console.error('ERR', e.message); process.exit(1); });
