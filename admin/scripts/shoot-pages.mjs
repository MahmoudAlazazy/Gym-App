/**
 * Measures the console at three widths, page by page.
 *
 * The question each page has to answer is narrow: does anything stick out
 * sideways, does the shell fit, does a table keep its columns inside its own
 * frame. This script loads every screen from the build against the live API and
 * reports the numbers plus a screenshot per page at phone width, so the fixes
 * are made against what the pages actually do rather than what they look like.
 *
 * Run: node scripts/shoot-pages.mjs [width...]
 */
import { createServer } from 'node:http';
import { readFileSync, existsSync, mkdirSync } from 'node:fs';
import { extname, join, resolve } from 'node:path';
import { chromium } from 'playwright';

const ROOT = resolve('dist');
const OUT = '/downloads/responsive';
const PORT = 4322;
const API = 'https://fitclub-api-9nnt.onrender.com';
const TOKEN = readFileSync('/tmp/tok', 'utf8').trim();
const WIDTHS = process.argv.slice(2).map(Number).filter(Boolean);
const SIZES = WIDTHS.length ? WIDTHS : [360, 768, 1440];

async function firstIds() {
  const get = async (path) => {
    const r = await fetch(API + path, { headers: { authorization: `Bearer ${TOKEN}` } });
    const j = await r.json();
    return j?.data?.items?.[0] ?? null;
  };
  const client = await get('/api/v1/admin/users?role=client&page=1&limit=1');
  const coach = await get('/api/v1/admin/coaches?page=1&limit=1');
  return { client: client?.id, coach: coach?.user_id };
}

const PAGES = [
  ['overview', '/console/overview'],
  ['coaches', '/console/coaches'],
  ['clients', '/console/clients'],
  ['subscriptions', '/console/subscriptions'],
  ['money', '/console/money'],
  ['applications', '/console/applications'],
  ['plans', '/console/plans'],
  ['receipts', '/console/receipts'],
  ['notifications', '/console/notifications'],
  ['people', '/console/people'],
  ['settings', '/console/settings'],
  ['pages', '/console/pages'],
  ['audit', '/console/audit'],
];

PAGES.push(['undo', '/console/undo-preview']);
const ids = await firstIds();
if (ids.client) PAGES.push(['client-detail', `/console/clients/${ids.client}`]);
if (ids.coach) PAGES.push(['coach-detail', `/console/coaches/${ids.coach}`]);

const TYPES = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'text/javascript; charset=utf-8',
  '.css': 'text/css; charset=utf-8',
  '.woff2': 'font/woff2',
  '.png': 'image/png',
  '.svg': 'image/svg+xml',
};

const server = createServer(async (req, res) => {
  const url = new URL(req.url, 'http://localhost');
  if (url.pathname.startsWith('/api/')) {
    const upstream = await fetch(API + url.pathname + url.search, {
      headers: { authorization: `Bearer ${TOKEN}`, accept: 'application/json' },
    });
    const body = await upstream.text();
    res.writeHead(upstream.status, { 'content-type': 'application/json' });
    res.end(body);
    return;
  }
  const rel = url.pathname.replace(/^\/console/, '') || '/index.html';
  const file = join(ROOT, rel);
  const path = existsSync(file) && !rel.endsWith('/') ? file : join(ROOT, 'index.html');
  res.writeHead(200, { 'content-type': TYPES[extname(path)] || 'application/octet-stream' });
  res.end(readFileSync(path));
});

await new Promise((r) => server.listen(PORT, r));
mkdirSync(OUT, { recursive: true });

const browser = await chromium.launch();
for (const width of SIZES) {
  const page = await browser.newPage({ viewport: { width, height: 900 }, deviceScaleFactor: 2, locale: 'en-GB' });
  await page.addInitScript(
    ({ token }) => {
      window.localStorage.setItem('fitclub.admin.token', token);
      window.localStorage.setItem(
        'fitclub.admin.identity',
        JSON.stringify({
          id: '17b38984-2f5d-47df-a793-971f75a3afe2',
          email: 'malazazy101@gmail.com',
          fullName: 'Super Admin',
          role: 'admin',
        }),
      );
      window.localStorage.setItem('fitclub.console.locale', 'en');
    },
    { token: TOKEN },
  );
  for (const [name, path] of PAGES) {
    await page.goto(`http://localhost:${PORT}${path}`, { waitUntil: 'networkidle' });
    await page.waitForTimeout(700);
    const metrics = await page.evaluate(() => {
      const doc = document.documentElement;
      const overflow = doc.scrollWidth - window.innerWidth;
      const wide = [];
      for (const el of document.querySelectorAll('body *')) {
        const rect = el.getBoundingClientRect();
        if (rect.width > window.innerWidth + 1 && el.children.length === 0) {
          const style = getComputedStyle(el);
          if (style.overflowX !== 'auto' && style.overflowX !== 'scroll') {
            wide.push(`${el.tagName.toLowerCase()}.${String(el.className).slice(0, 30)} ${Math.round(rect.width)}px :: ${String(el.textContent).replace(/\s+/g, ' ').slice(0, 60)}`);
          }
        }
      }
      return { overflow, wide: wide.slice(0, 4), failed: document.body.innerText.includes('COULD NOT BE SHOWN') };
    });
    const flag = metrics.overflow > 0 || metrics.failed ? 'OVERFLOW' : 'ok';
    console.log(`${width} ${name.padEnd(14)} ${flag} overflow=${metrics.overflow}${metrics.failed ? ' SCREEN-FAILED' : ''}${metrics.wide.length ? ' wide: ' + metrics.wide.join(' | ') : ''}`);
    if (width === 360 || name === 'undo') {
      await page.screenshot({ path: join(OUT, `${name}-${width}.png`), fullPage: false });
    }
  }
  await page.close();
}
await browser.close();
server.close();
