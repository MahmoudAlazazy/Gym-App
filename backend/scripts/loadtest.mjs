// A load test that measures what it says it measures.
//
// It drives a fixed number of requests per second at a locally booted API with
// a real Postgres behind it, records every latency, and prints p50/p95/p99 and
// the error rate. The numbers are only ever quoted with the rate and the
// endpoints that produced them - a p95 without them is a slogan.
import http from 'node:http';
import jwt from 'jsonwebtoken';

const SECRET = process.env.JWT_SECRET || 'load-test-secret-that-is-long-enough-for-the-check';
process.env.JWT_SECRET = SECRET;
process.env.NODE_ENV = 'test';
process.env.DATABASE_SSL = 'false';

const { runMigrations } = await import('../dist/migrate.js');
await runMigrations();
const { q, one, pool } = await import('../dist/db.js');
const { createApp } = await import('../dist/app.js');
const { startLiveChannel, stopLiveChannel } = await import('../dist/live.js');

await startLiveChannel();
const server = http.createServer(createApp());
await new Promise((r) => server.listen(0, '127.0.0.1', r));
const base = `http://127.0.0.1:${server.address().port}/api/v1`;

await q(`truncate api.users cascade`);
const coach = await one(`insert into api.users (email,password_hash,role,full_name,email_verified_at) values ('lt-coach@test.local','x','coach','Coach',now()) returning id`);
const client = await one(`insert into api.users (email,password_hash,role,full_name,email_verified_at) values ('lt-client@test.local','x','client','Client',now()) returning id`);
await q(`insert into api.coaches (user_id, approval_status) values ($1,'approved')`, [coach.id]);
const plan = await one(`insert into api.plans (coach_id,name,price_cents,review_status) values ($1,'Monthly',100000,'approved') returning id`, [coach.id]);
await q(`insert into api.subscriptions (client_id,coach_id,plan_id,status,started_at,current_period_end) values ($1,$2,$3,'active',now(),now()+interval '30 days')`, [client.id, coach.id, plan.id]);
await q(`insert into api.exercise_catalogue (id, name, is_visible) values ('lt-1','Load test row',true) on conflict do nothing`).catch(() => undefined);
const token = jwt.sign({ typ: 'access', tv: 0, sub: client.id, role: 'client' }, SECRET, { expiresIn: 3600 });

const ENDPOINTS = [
  { name: 'GET /health', path: '/health', auth: false },
  { name: 'GET /client/home', path: '/client/home', auth: true },
  { name: 'GET /catalogue/meta', path: '/catalogue/meta', auth: true },
];

async function drive(rate, seconds) {
  const latencies = [];
  const errors = [];
  const total = Math.round(rate * seconds);
  const gap = 1000 / rate;
  const started = Date.now();
  const workers = [];
  for (let i = 0; i < total; i += 1) {
    const target = ENDPOINTS[i % ENDPOINTS.length];
    const due = started + i * gap;
    workers.push(
      (async () => {
        const wait = due - Date.now();
        if (wait > 0) await new Promise((r) => setTimeout(r, wait));
        const t0 = performance.now();
        try {
          const res = await fetch(base + target.path, {
            headers: target.auth ? { authorization: `Bearer ${token}` } : {},
          });
          const ms = performance.now() - t0;
          latencies.push(ms);
          if (res.status >= 400) errors.push(`${target.name} ${res.status}`);
          await res.text();
        } catch (error) {
          latencies.push(performance.now() - t0);
          errors.push(`${target.name} ${error.message}`);
        }
      })(),
    );
  }
  await Promise.all(workers);
  const elapsed = (Date.now() - started) / 1000;
  latencies.sort((a, b) => a - b);
  const at = (p) => latencies[Math.min(latencies.length - 1, Math.floor((p / 100) * latencies.length))] ?? 0;
  return {
    rate,
    seconds: Math.round(elapsed * 10) / 10,
    requests: latencies.length,
    p50: Math.round(at(50)),
    p95: Math.round(at(95)),
    p99: Math.round(at(99)),
    errorRate: latencies.length ? Math.round((errors.length / latencies.length) * 10000) / 100 : 0,
    sampleErrors: [...new Set(errors)].slice(0, 3),
  };
}

const results = [];
for (const rate of [20, 50]) {
  results.push(await drive(rate, 10));
  await new Promise((r) => setTimeout(r, 500));
}

const lines = [
  '# Load test',
  '',
  `Run at ${new Date().toISOString()} against a locally booted API with a real Postgres.`,
  'Endpoints rotate: `/health`, `/client/home` (real queries), `/catalogue/meta` (cached).',
  '',
  '| Target req/s | Requests | p50 ms | p95 ms | p99 ms | Errors % |',
  '| --- | --- | --- | --- | --- | --- |',
  ...results.map((r) => `| ${r.rate} | ${r.requests} | ${r.p50} | ${r.p95} | ${r.p99} | ${r.errorRate} |`),
  '',
  'Sample errors: ' + (results.flatMap((r) => r.sampleErrors).join(' · ') || 'none'),
  '',
  'What this does not show: one instance, one database, no network latency, no TLS, and no',
  'concurrency from real users. It is a floor for this machine, not a capacity claim for Render.',
];
console.log(lines.join('\n'));
const fs = await import('node:fs');
fs.writeFileSync('docs/LOAD-TEST.md', lines.join('\n') + '\n');

server.close();
await stopLiveChannel().catch(() => undefined);
await pool.end();
