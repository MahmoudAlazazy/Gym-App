/**
 * Renders the plans screen as it will look once the club writes plans too, one
 * image per screen, for approval before anything is merged.
 *
 * The change is not in the shipped console yet. This script serves the build,
 * answers the API from fixed rows, opens the screen, and writes one PNG per
 * state to /downloads/plans.
 *
 * Run: node scripts/shoot-plans.mjs   (after npm run build:console)
 */
import { createServer } from 'node:http';
import { readFileSync, existsSync, mkdirSync } from 'node:fs';
import { extname, join, resolve } from 'node:path';
import { chromium } from 'playwright';

const ROOT = resolve('dist');
const OUT = '/downloads/plans';
const PORT = 4321;

const TYPES = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'text/javascript; charset=utf-8',
  '.css': 'text/css; charset=utf-8',
  '.woff2': 'font/woff2',
  '.png': 'image/png',
  '.svg': 'image/svg+xml',
};

/* ------------------------------ the rows ------------------------------ */

/** The club's own plan: no coach, so it is shown on every coach's page. */
const clubPlan = {
  id: 'plan-club-monthly',
  coach_id: null,
  coach_name: null,
  coach_email: null,
  origin: 'admin',
  name: 'Club monthly',
  name_ar: 'باقة النادي الشهرية',
  price_cents: 80000,
  currency: 'EGP',
  interval_months: 1,
  sessions_per_month: 8,
  features: ['Gym access', 'Monthly measurement', 'Group class'],
  features_ar: ['دخول الجيم', 'قياس شهري', 'حصة جماعية'],
  review_status: 'approved',
  review_note: null,
  reviewed_by_name: 'Mahmoud',
  is_active: true,
  updated_at: '2026-12-25T03:10:00.000Z',
};

/** A plan the admin wrote for one coach: on that coach's page alone. */
const coachPlanFromAdmin = {
  ...clubPlan,
  id: 'plan-ahmed-quarter',
  coach_id: 'co-ahmed',
  coach_name: 'Ahmed Samir',
  coach_email: 'ahmed.samir@example.com',
  name: 'Three months with Ahmed',
  name_ar: '٣ شهور مع أحمد',
  price_cents: 210000,
  interval_months: 3,
  sessions_per_month: 12,
  features_ar: ['١٢ جلسة شهريًا', 'متابعة أسبوعية', 'خطة أكل'],
  features: ['12 sessions a month', 'Weekly check-in', 'Meal plan'],
  updated_at: '2026-12-25T03:12:00.000Z',
};

/** A coach's own plan, still waiting: the review this screen already did. */
const coachPending = {
  ...clubPlan,
  id: 'plan-hassan-pending',
  coach_id: 'co-hassan',
  coach_name: 'Hassan Ibrahim',
  coach_email: 'hassan.ibrahim@example.com',
  origin: 'coach',
  name: '12 sessions · 1 month',
  name_ar: '١٢ جلسة · شهر',
  price_cents: 250000,
  sessions_per_month: 12,
  features: ['Weekly check-in', 'Form review', 'Meal plan'],
  features_ar: ['متابعة أسبوعية', 'مراجعة الأداء', 'خطة أكل'],
  review_status: 'pending',
  reviewed_by_name: null,
  is_active: false,
  updated_at: '2026-12-23T18:20:00.000Z',
};

const coachOptions = [
  { user_id: 'co-ahmed', display_name: 'Ahmed Samir', full_name: 'Ahmed Samir', avatar_url: null, headline: 'Strength', city: 'Cairo', is_listed: true, applied_at: null, clients_count: 14, active_clients: 14, rating: 4.8, reviews_count: 21 },
  { user_id: 'co-hassan', display_name: 'Hassan Ibrahim', full_name: 'Hassan Ibrahim', avatar_url: null, headline: 'Fat loss', city: 'Alexandria', is_listed: true, applied_at: null, clients_count: 9, active_clients: 9, rating: 4.6, reviews_count: 12 },
];

const routes = [
  [/^\/api\/v1\/auth\/login$/, () => ({ access_token: 'a', refresh_token: 'r', user: { id: 'admin1', email: 'admin@fitclub.test', role: 'admin', full_name: 'Mahmoud' } })],
  [/^\/api\/v1\/auth\/me$/, () => ({ user: { id: 'admin1', email: 'admin@fitclub.test', role: 'admin', full_name: 'Mahmoud', status: 'active' } })],
  [/^\/api\/v1\/admin\/overview$/, () => ({ users: { total: 40, clients: 30, coaches: 10, suspended: 1 }, subscriptions: { pending: 3, active: 24 }, receipts: { waiting: 2 }, coaches_clients: 24, signups: [], revenue: [] })],
  [/^\/api\/v1\/admin\/coaches$/, () => ({ items: coachOptions, total: coachOptions.length, page: 1, limit: 200 })],
  [/^\/api\/v1\/admin\/plans$/, () => ({ items: [clubPlan, coachPlanFromAdmin, coachPending], total: 3, page: 1, limit: 10 })],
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
    name: '1-plans-list-and-club-plan',
    path: '/console/plans',
    async open(page) {
      // The default filter is the review queue; the club's plans are on sale, so
      // this image shows the whole list.
      await page.getByRole('button', { name: 'All', exact: true }).click();
      await page.waitForTimeout(300);
      await page.getByText('باقة النادي الشهرية').first().click();
      await page.waitForTimeout(400);
    },
  },
  {
    name: '2-new-plan-all-coaches',
    path: '/console/plans',
    async open(page) {
      await page.getByRole('button', { name: 'New plan', exact: true }).click();
      await page.getByRole('dialog').waitFor();
      await page.locator('#plan-name-ar').fill('باقة النادي ربع سنوية');
      await page.locator('#plan-name-en').fill('Club quarterly');
      await page.locator('#plan-price').fill('2100');
      await page.getByLabel('Length').selectOption('3');
      await page.locator('#plan-sessions').fill('12');
      await page.locator('#plan-features-ar').fill('١٢ جلسة شهريًا\nقياس شهري\nدخول الجيم');
      await page.locator('#plan-features-en').fill('12 sessions a month\nMonthly measurement\nGym access');
      await page.waitForTimeout(250);
    },
  },
  {
    name: '3-new-plan-one-coach',
    path: '/console/plans',
    async open(page) {
      await page.getByRole('button', { name: 'New plan', exact: true }).click();
      await page.getByRole('dialog').waitFor();
      await page.getByLabel('Who is it for?').selectOption('co-ahmed');
      await page.locator('#plan-name-ar').fill('٣ شهور مع أحمد');
      await page.locator('#plan-name-en').fill('Three months with Ahmed');
      await page.locator('#plan-price').fill('2100');
      await page.getByLabel('Length').selectOption('3');
      await page.locator('#plan-sessions').fill('12');
      await page.locator('#plan-features-ar').fill('١٢ جلسة شهريًا\nمتابعة أسبوعية\nخطة أكل');
      await page.locator('#plan-features-en').fill('12 sessions a month\nWeekly check-in\nMeal plan');
      await page.waitForTimeout(250);
    },
  },
];

mkdirSync(OUT, { recursive: true });

await new Promise((done) => server.listen(PORT, done));

const browser = await chromium.launch();
const only = process.env.SHOT ?? '';
const list = only ? SHOTS.filter((shot) => shot.name.includes(only)) : SHOTS;
const results = [];

const context = await browser.newContext({ viewport: { width: 1440, height: 900 }, deviceScaleFactor: 2 });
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
page.setDefaultTimeout(5000);
page.on('pageerror', (error) => console.error(`page error: ${error.message}`));

for (const shot of list) {
  try {
    await page.goto(`http://localhost:${PORT}${shot.path}`, { waitUntil: 'domcontentloaded', timeout: 8000 });
    await page.waitForTimeout(900);
    if (shot.open) await shot.open(page);
    await page.waitForTimeout(350);
    const file = join(OUT, `${shot.name}.png`);
    await page.screenshot({ path: file });
    results.push({ shot: shot.name, ok: true, file });
  } catch (error) {
    results.push({ shot: shot.name, ok: false, error: String(error).split('\n')[0] });
    await page.screenshot({ path: join(OUT, `${shot.name}-failed.png`) }).catch(() => {});
  }
}

await browser.close();
server.close();
console.log(JSON.stringify(results, null, 2));
