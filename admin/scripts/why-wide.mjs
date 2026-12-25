/** Finds what actually pushes a page wider than the viewport, one level at a time. */
import { createServer } from 'node:http';
import { readFileSync, existsSync } from 'node:fs';
import { extname, join, resolve } from 'node:path';
import { chromium } from 'playwright';

const ROOT = resolve('dist');
const PORT = 4323;
const API = 'https://fitclub-api-9nnt.onrender.com';
const TOKEN = readFileSync('/tmp/tok', 'utf8').trim();
const TARGET = process.argv[2] || '/console/coaches';
const TYPES = { '.html': 'text/html; charset=utf-8', '.js': 'text/javascript; charset=utf-8', '.css': 'text/css; charset=utf-8', '.woff2': 'font/woff2', '.png': 'image/png', '.svg': 'image/svg+xml' };

const server = createServer(async (req, res) => {
  const url = new URL(req.url, 'http://localhost');
  if (url.pathname.startsWith('/api/')) {
    const up = await fetch(API + url.pathname + url.search, { headers: { authorization: `Bearer ${TOKEN}`, accept: 'application/json' } });
    res.writeHead(up.status, { 'content-type': 'application/json' });
    res.end(await up.text());
    return;
  }
  const rel = url.pathname.replace(/^\/console/, '') || '/index.html';
  const file = join(ROOT, rel);
  const path = existsSync(file) && !rel.endsWith('/') ? file : join(ROOT, 'index.html');
  res.writeHead(200, { 'content-type': TYPES[extname(path)] || 'application/octet-stream' });
  res.end(readFileSync(path));
});
await new Promise((r) => server.listen(PORT, r));

const browser = await chromium.launch();
const page = await browser.newPage({ viewport: { width: 360, height: 900 } });
await page.addInitScript(({ token }) => {
  window.localStorage.setItem('fitclub.admin.token', token);
  window.localStorage.setItem('fitclub.admin.identity', JSON.stringify({ id: '17b38984-2f5d-47df-a793-971f75a3afe2', email: 'malazazy101@gmail.com', fullName: 'Super Admin', role: 'admin' }));
  window.localStorage.setItem('fitclub.console.locale', 'en');
}, { token: TOKEN });
await page.goto(`http://localhost:${PORT}${TARGET}`, { waitUntil: 'networkidle' });
await page.waitForTimeout(900);
const out = await page.evaluate(() => {
  const rows = [];
  const walk = (el, depth) => {
    const style = getComputedStyle(el);
    if (style.overflowX !== 'auto' && style.overflowX !== 'scroll' && style.overflowX !== 'hidden') {
      if (el.getBoundingClientRect().width > 330) {
        rows.push(`${'  '.repeat(depth)}${el.tagName.toLowerCase()}.${String(el.className).slice(0, 46)} w=${Math.round(el.getBoundingClientRect().width)} :: ${String(el.textContent).replace(/\s+/g, ' ').slice(0, 45)}`);
      } else if (el.scrollWidth > el.clientWidth + 1 && el.clientWidth > 0) {
        rows.push(`${'  '.repeat(depth)}${el.tagName.toLowerCase()}.${String(el.className).slice(0, 46)} client=${el.clientWidth} scroll=${el.scrollWidth} minW=${style.minWidth} :: ${String(el.textContent).replace(/\s+/g, ' ').slice(0, 50)}`);
      }
    }
    for (const child of el.children) walk(child, depth + 1);
  };
  walk(document.body, 0);
  return rows.slice(0, 14);
});
console.log(out.join('\n'));
await browser.close();
server.close();
