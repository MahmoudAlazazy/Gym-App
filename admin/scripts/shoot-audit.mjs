/**
 * Renders the audit-log screen, for the owner's approval before it goes in.
 *
 * The screen is not in the shipped console yet: it is a new screen, and that
 * waits for his word. This script serves the build and answers /api/v1 from the
 * LIVE API, with a real admin session, so the image shows the trail the API
 * actually holds rather than rows written for a picture.
 *
 * Run: node scripts/shoot-audit.mjs
 */
import { createServer } from 'node:http';
import { readFileSync, existsSync, mkdirSync } from 'node:fs';
import { extname, join, resolve } from 'node:path';
import { chromium } from 'playwright';

const ROOT = resolve('dist');
const OUT = '/downloads/audit';
const PORT = 4321;
const API = 'https://fitclub-api-9nnt.onrender.com';
const TOKEN = readFileSync('/tmp/tok', 'utf8').trim();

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
const page = await browser.newPage({ viewport: { width: 1440, height: 1000 }, deviceScaleFactor: 2, locale: 'en-GB' });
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

await page.goto(`http://localhost:${PORT}/console/audit`, { waitUntil: 'networkidle' });
await page.waitForSelector('table tbody tr', { timeout: 20000 });
await page.waitForTimeout(800);
const rows = await page.locator('table tbody tr').count();
await page.screenshot({ path: join(OUT, 'audit-log.png'), fullPage: true });
console.log(`rows on screen: ${rows}`);
await browser.close();
server.close();
