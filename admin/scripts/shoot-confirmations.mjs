/**
 * Renders the confirmation dialogs, one image per screen, for approval.
 *
 * The dialogs are not wired into the shipped console yet: they change what a
 * screen looks like, and that waits for the owner's word. This script serves the
 * build, answers the API from a fixed set of rows, opens each screen, presses
 * the action that now asks twice, and writes one PNG per screen to
 * /downloads/confirmations.
 *
 * Run: node scripts/shoot-confirmations.mjs   (after npm run build:console)
 */
import { createServer } from 'node:http';
import { readFileSync, existsSync, mkdirSync } from 'node:fs';
import { extname, join, resolve } from 'node:path';
import { chromium } from 'playwright';

const ROOT = resolve('dist');
const OUT = process.env.SHOT_OUT || '/downloads/confirmations';
const WIDTH = Number(process.env.SHOT_WIDTH || 1440);
const HEIGHT = Number(process.env.SHOT_HEIGHT || 900);
const PORT = 4319;

const TYPES = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'text/javascript; charset=utf-8',
  '.css': 'text/css; charset=utf-8',
  '.woff2': 'font/woff2',
  '.png': 'image/png',
  '.svg': 'image/svg+xml',
};

/* ------------------------------ the rows ------------------------------ */

const receipt = {
  id: 'r1',
  client_id: 'c1',
  status: 'pending',
  receipt_url: 'https://example.invalid/receipt.png',
  reviewed_at: null,
  review_note: null,
  created_at: '2026-12-24T09:12:00.000Z',
  client_name: 'Mostafa Adel',
  coach_name: 'Ahmed Samir',
  plan_name: '12 sessions · 1 month',
  price_cents: 250000,
  currency: 'EGP',
  interval_months: 1,
  reviewed_by_name: null,
};

const application = {
  id: 'a1',
  coach_id: 'co1',
  status: 'pending',
  created_at: '2026-12-22T11:00:00.000Z',
  reviewed_at: null,
  review_note: null,
  reviewed_by_name: null,
  full_name: 'Hassan Ibrahim',
  email: 'hassan.ibrahim@example.com',
  phone: '+20 100 555 0199',
  country: 'Egypt',
  date_of_birth: '1994-03-08',
  specialities: ['Strength', 'Rehab'],
  years_experience: 6,
  certifications: 'NSCA-CSCS, FMS level 2',
  bio: 'Six years coaching, the last two online.',
  verification_url: 'https://example.invalid/cert.png',
};

const plan = {
  id: 'p1',
  coach_id: 'co1',
  coach_name: 'Ahmed Samir',
  coach_email: 'ahmed.samir@example.com',
  name: '12 sessions · 1 month',
  name_ar: '١٢ جلسة · شهر',
  price_cents: 250000,
  currency: 'EGP',
  interval_months: 1,
  sessions_per_month: 12,
  features: ['Weekly check-in', 'Form review', 'Meal plan'],
  features_ar: ['متابعة أسبوعية', 'مراجعة الأداء', 'خطة أكل'],
  review_status: 'pending',
  review_note: null,
  reviewed_by_name: null,
  is_active: false,
  updated_at: '2026-12-23T18:20:00.000Z',
};

const client = {
  user: {
    id: 'c1',
    full_name: 'Mostafa Adel',
    avatar_url: null,
    phone: '+20 101 222 3344',
    status: 'active',
    created_at: '2026-11-02T10:00:00.000Z',
  },
  subscription: {
    id: 's1',
    coach_id: 'co1',
    coach_name: 'Ahmed Samir',
    plan_name: '12 sessions · 1 month',
    price_cents: 250000,
    currency: 'EGP',
    interval_months: 1,
    status: 'active',
    started_at: '2026-11-20T00:00:00.000Z',
    current_period_end: '2027-01-20T00:00:00.000Z',
  },
  payments: [],
  goal: null,
  last_activity: { at: '2026-12-24T07:00:00.000Z', what: 'workout' },
  program: null,
  progress: null,
  form_checks: null,
  money: null,
};

const coach = {
  coach: {
    id: 'co1',
    name: 'Ahmed Samir',
    avatar_url: null,
    email: 'ahmed.samir@example.com',
    headline: 'Strength coach, Cairo',
    bio: null,
    city: 'Cairo',
    specialities: ['Strength'],
    years_experience: 8,
    rating: 4.8,
    reviews_count: 21,
    clients_count: 14,
    is_listed: true,
    applied_at: '2026-10-01T00:00:00.000Z',
    account_status: 'active',
  },
  plans: [plan],
  clients: [],
  active_subscriptions: 14,
  earnings: { gross_cents: 3150000, currency: 'EGP', payment_count: 14 },
};

const pageRow = {
  slug: 'privacy',
  title_ar: 'الخصوصية',
  title_en: 'Privacy',
  published: false,
  updated_at: '2026-12-20T12:00:00.000Z',
};

const routes = [
  [/^\/api\/v1\/auth\/login$/, () => ({ access_token: 'a', refresh_token: 'r', user: { id: 'admin1', email: 'admin@fitclub.test', role: 'admin', full_name: 'Mahmoud' } })],
  [/^\/api\/v1\/auth\/me$/, () => ({ user: { id: 'admin1', email: 'admin@fitclub.test', role: 'admin', full_name: 'Mahmoud', status: 'active' } })],
  [/^\/api\/v1\/admin\/overview$/, () => ({ users: { total: 40, clients: 30, coaches: 10, suspended: 1 }, subscriptions: { pending: 3, active: 24 }, receipts: { waiting: 2 }, coaches_clients: 24, signups: [], revenue: [] })],
  [/^\/api\/v1\/admin\/receipts/, () => ({ items: [receipt], total: 1, page: 1, limit: 20 })],
  [/^\/api\/v1\/admin\/coach-applications/, () => ({ items: [application], total: 1, total_all: 1, page: 1, limit: 10 })],
  [/^\/api\/v1\/admin\/plans/, () => ({ items: [plan], total: 1, page: 1, limit: 10 })],
  [/^\/api\/v1\/admin\/clients\/c1$/, () => client],
  [/^\/api\/v1\/admin\/coaches\/co1$/, () => coach],
  [/^\/api\/v1\/admin\/coaches/, () => ({ items: [{ user_id: 'co1', display_name: 'Ahmed Samir', full_name: 'Ahmed Samir', avatar_url: null, headline: 'Strength coach, Cairo', city: 'Cairo', is_listed: true, applied_at: null, clients_count: 14, active_clients: 14, rating: 4.8, reviews_count: 21 }], total: 1, page: 1, limit: 20 })],
  [/^\/api\/v1\/admin\/users/, () => ({ items: [], total: 0, page: 1, limit: 20 })],
  [/^\/api\/v1\/admin\/settings$/, () => ({ settings: [{ key: 'commission', value: {}, updated_at: '2026-12-19T08:00:00.000Z' }], commission: { coach_subscription_percent: 15, client_payment_percent: 5, basis: 'both' } })],
  [/^\/api\/v1\/admin\/revenue$/, () => ({ commission: { coach_subscription_percent: 15, client_payment_percent: 5 }, items: [] })],
  [/^\/api\/v1\/admin\/coach-earnings$/, () => ({ commission: {}, items: [{ coach_id: 'co1', coach_name: 'Ahmed Samir', gross_cents: 3150000, payments: 14, last_payment_at: '2026-12-22T10:00:00.000Z' }] })],
  [/^\/api\/v1\/admin\/subscriptions/, () => ({ items: [], total: 0 })],
  [/^\/api\/v1\/admin\/payments/, () => ({ items: [], total: 0 })],
  [/^\/api\/v1\/admin\/content\/pages$/, () => ({ items: [pageRow] })],
  [/^\/api\/v1\/content\/pages\//, () => ({ page: { ...pageRow, body_ar: 'نص الخصوصية', body_en: 'Privacy text' } })],
  [/^\/api\/v1\/admin\/announcements/, () => ({ items: [], total: 0 })],
];

function answer(pathname) {
  const clean = pathname.replace(/\/+$/, '');
  for (const [pattern, make] of routes) {
    if (pattern.test(clean)) return { data: make() };
  }
  return { data: {} };
}

/* ------------------------------ the server ------------------------------ */

const server = createServer((req, res) => {
  const url = new URL(req.url, `http://localhost:${PORT}`);
  let file = join(ROOT, url.pathname.replace(/^\/console/, ''));
  if (!existsSync(file) || !extname(file)) file = join(ROOT, 'index.html');
  res.setHeader('content-type', TYPES[extname(file)] ?? 'application/octet-stream');
  res.end(readFileSync(file));
});

/* ------------------------------ the shots ------------------------------ */

const SHOTS = [
  {
    name: '1-receipts-approve',
    path: '/console/receipts',
    async open(page) {
      await page.getByText('Mostafa Adel').first().click();
      await page.getByRole('button', { name: 'Approve', exact: true }).click();
    },
  },
  {
    name: '2-applications-approve',
    path: '/console/applications',
    async open(page) {
      await page.getByText('Hassan Ibrahim').first().click();
      await page.getByRole('button', { name: 'Approve', exact: true }).click();
    },
  },
  {
    name: '3-plans-approve',
    path: '/console/plans',
    async open(page) {
      await page.getByText('Ahmed Samir').first().click();
      await page.getByRole('button', { name: 'Put it on sale' }).click();
    },
  },
  {
    name: '4-client-suspend',
    path: '/console/clients/c1',
    async open(page) {
      await page.getByRole('button', { name: 'Suspend account' }).click();
    },
  },
  {
    name: '5-coach-suspend',
    path: '/console/coaches/co1',
    async open(page) {
      await page.getByRole('button', { name: 'Suspend account' }).click();
    },
  },
  {
    name: '6-settings-save',
    path: '/console/settings',
    async open(page) {
      await page.getByRole('button', { name: 'Save', exact: true }).click();
    },
  },
  {
    name: '7-page-publish',
    path: '/console/pages',
    async open(page) {
      await page.getByText('الخصوصية').first().click();
      await page.getByRole('button', { name: 'Publish', exact: true }).click();
    },
  },
];

mkdirSync(OUT, { recursive: true });

await new Promise((done) => server.listen(PORT, done));

const browser = await chromium.launch();
const only = process.env.SHOT ?? '';
const PLAIN = [
  { name: 'receipts-plain', path: '/console/receipts' },
  { name: 'settings-plain', path: '/console/settings' },
];
const all = process.env.PLAIN ? PLAIN : SHOTS;
const list = only ? all.filter((shot) => shot.name.includes(only)) : all;
const results = [];

const context = await browser.newContext({ viewport: { width: WIDTH, height: HEIGHT }, deviceScaleFactor: 2 });
await context.addInitScript(
  ({ table }) => {
    window.localStorage.setItem('fitclub.admin.token', 'a');
    window.localStorage.setItem('fitclub.admin.refresh', 'r');
    window.localStorage.setItem(
      'fitclub.admin.identity',
      JSON.stringify({ userId: 'admin1', email: 'admin@fitclub.test', fullName: 'Mahmoud', role: 'admin' }),
    );
    window.localStorage.setItem('fitclub.console.locale', 'en');
    const compiled = table.map(([source, body]) => [new RegExp(source), body]);
    const real = window.fetch.bind(window);
    window.fetch = async (input, init) => {
      const url = typeof input === 'string' ? input : input.url;
      const parsed = new URL(url, window.location.origin);
      if (!parsed.pathname.startsWith('/api/')) return real(input, init);
      const path = parsed.pathname.replace(/\/+$/, '');
      const hit = compiled.find(([pattern]) => pattern.test(path));
      return new Response(JSON.stringify(hit ? hit[1] : { data: {} }), {
        status: 200,
        headers: { 'content-type': 'application/json' },
      });
    };
  },
  { table: routes.map(([pattern, make]) => [pattern.source, { data: make() }]) },
);

const page = await context.newPage();
page.setDefaultTimeout(4000);
page.on('pageerror', (error) => console.error(`page error: ${error.message}`));

for (const shot of list) {
  try {
    await page.goto(`http://localhost:${PORT}${shot.path}`, { waitUntil: 'domcontentloaded', timeout: 8000 });
    await page.waitForTimeout(700);
    if (shot.open) {
      await shot.open(page);
      await page.getByRole('dialog').waitFor({ timeout: 4000 });
    }
    await page.waitForTimeout(250);
    const file = join(OUT, `${shot.name}.png`);
    await page.screenshot({ path: file });
    // The strip at the bottom of a list, where the pager and the counts live.
    const pager = page.locator('p.num').first();
    if (await pager.count()) {
      const box = await pager.boundingBox();
      if (box) {
        await page.screenshot({
          path: join(OUT, `${shot.name}-pager.png`),
          clip: { x: Math.max(0, box.x - 340), y: Math.max(0, box.y - 26), width: 700, height: 90 },
        });
      }
    }
    results.push({ shot: shot.name, ok: true, file });
  } catch (error) {
    results.push({ shot: shot.name, ok: false, error: String(error).split('\n')[0] });
    await page.screenshot({ path: join(OUT, `${shot.name}-failed.png`) }).catch(() => {});
  }
}

await browser.close();
server.close();
console.log(JSON.stringify(results, null, 2));
