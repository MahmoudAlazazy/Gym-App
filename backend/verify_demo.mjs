import fs from 'node:fs';
const API = 'https://fitclub-api-9nnt.onrender.com';
const PW = fs.readFileSync('/tmp/demo_pw.txt','utf8').trim();
const acc = {
  coach: 'coach.sara@fitclub-demo.test',
  c1: 'omar.khaled@fitclub-demo.test',
  c2: 'nour.adel@fitclub-demo.test',
  c3: 'youssef.samir@fitclub-demo.test',
  c4: 'hana.mostafa@fitclub-demo.test',
};
const call = async (path, tok) => {
  const r = await fetch(API + path, { headers: tok ? { Authorization: 'Bearer ' + tok } : {} });
  let body = null;
  try { body = await r.json(); } catch { body = null; }
  return { code: r.status, body };
};
const login = async (email) => {
  const r = await fetch(API + '/api/auth/login', { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify({ email, password: PW }) });
  const b = await r.json().catch(() => null);
  return { code: r.status, token: b?.access_token ?? b?.tokens?.access_token ?? b?.accessToken, body: b };
};
const out = {};
for (const [k, email] of Object.entries(acc)) {
  const l = await login(email);
  out[k] = { login: l.code, token: Boolean(l.token) };
  if (!l.token) { out[k].err = JSON.stringify(l.body).slice(0, 200); continue; }
  fs.writeFileSync(`/tmp/tok_${k}.txt`, l.token);
}
const t = (k) => fs.existsSync(`/tmp/tok_${k}.txt`) ? fs.readFileSync(`/tmp/tok_${k}.txt`,'utf8') : null;
if (t('coach')) {
  const me = await call('/api/coach/me', t('coach'));
  out.coachMe = { code: me.code, status: me.body?.approval_status ?? me.body?.coach?.approval_status, name: me.body?.full_name ?? me.body?.user?.full_name };
  const cl = await call('/api/coach/clients?limit=50', t('coach'));
  out.coachClients = { code: cl.code, total: cl.body?.total, names: (cl.body?.items ?? []).map(i => i.full_name ?? i.name) };
  const subs = await call('/api/coach/subscriptions', t('coach'));
  out.coachSubs = { code: subs.code, items: (subs.body?.items ?? []).map(i => `${i.client_name}:${i.status}:${i.plan_name}`) };
  const plans = await call('/api/coach/plans', t('coach'));
  out.coachPlans = { code: plans.code, count: (plans.body?.items ?? []).length };
  const chat = await call('/api/coach/chat/' + out_c1(), t('coach'));
  out.coachChat = { code: chat.code, count: (chat.body?.items ?? chat.body?.messages ?? []).length };
}
function out_c1(){ return fs.readFileSync('/tmp/c1id.txt','utf8').trim(); }
if (t('c1')) {
  const p = await call('/api/client/program', t('c1'));
  out.c1Program = { code: p.code, title: p.body?.program?.title, days: (p.body?.days ?? []).length, coach: p.body?.program?.coach_name, week: p.body?.week_index };
  const pr = await call('/api/client/progress', t('c1'));
  out.c1Progress = { code: pr.code, done: pr.body?.workouts?.done, total: pr.body?.workouts?.total, sets: pr.body?.sets?.sets, sessions: (pr.body?.sessions ?? []).length, weights: (pr.body?.weight_history ?? []).length, week: pr.body?.week_sets };
  const ch = await call('/api/client/chat', t('c1'));
  out.c1Chat = { code: ch.code, count: (ch.body?.items ?? ch.body?.messages ?? []).length };
  const co = await call('/api/client/coach', t('c1'));
  out.c1Coach = { code: co.code, name: co.body?.coach?.full_name ?? co.body?.full_name, status: co.body?.subscription?.status ?? co.body?.status };
}
if (t('c3')) {
  const co = await call('/api/client/coach', t('c3'));
  out.c3Coach = { code: co.code, status: co.body?.subscription?.status ?? co.body?.status, raw: JSON.stringify(co.body).slice(0,180) };
  const p = await call('/api/client/program', t('c3'));
  out.c3Program = { code: p.code, program: p.body?.program ?? null };
}
if (t('c4')) {
  const p = await call('/api/client/program', t('c4'));
  out.c4Program = { code: p.code, program: p.body?.program ?? null, days: (p.body?.days ?? []).length };
  const co = await call('/api/client/coach', t('c4'));
  out.c4Coach = { code: co.code, status: co.body?.subscription?.status ?? co.body?.status };
}
const dir = await call('/api/client/coaches?limit=50', t('c1'));
out.directory = { code: dir.code, total: dir.body?.total, hasSara: (dir.body?.items ?? []).some(i => String(i.full_name ?? '').includes('سارة')) };
console.log(JSON.stringify(out, null, 1));
