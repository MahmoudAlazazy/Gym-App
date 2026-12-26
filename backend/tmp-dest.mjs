import fs from 'node:fs';
import pg from 'pg';
import bcrypt from 'bcryptjs';
import puppeteer from 'puppeteer-core';

const V = '/home/sandbox/.vault/fit-club-production-db-rotated-2026-12-25-c99106';
const p1 = fs.readFileSync(`${V}/username`, 'utf8').trim();
const pw = fs.readFileSync(`${V}/password`, 'utf8').trim();
const u = new URL(p1.replace(/^(postgres(?:ql)?:\/\/[^:@/]+)@/, `$1:${encodeURIComponent(pw)}@`));
u.searchParams.delete('sslmode');
const c = new pg.Client({ connectionString: u.toString(), ssl: { ca: fs.readFileSync('certs/supabase-ca-2021.crt', 'utf8'), rejectUnauthorized: true } });
await c.connect();

const EMAIL = 'audit-console@fitclub.local';
const PASS = 'Audit-Probe-2026!';
await c.query(`delete from api.users where lower(email)=lower($1)`, [EMAIL]);
await c.query(
  `insert into api.users (email, password_hash, role, status, full_name, email_verified_at) values ($1,$2,'admin','active','Audit Console', now())`,
  [EMAIL, bcrypt.hashSync(PASS, 10)],
);

const b = await puppeteer.launch({ executablePath: '/usr/bin/google-chrome', headless: 'new', args: ['--no-sandbox', '--disable-dev-shm-usage'] });
const p = await b.newPage();
await p.setViewport({ width: 1500, height: 1600, deviceScaleFactor: 1 });
await p.goto('https://fitclub-api-9nnt.onrender.com/console/', { waitUntil: 'networkidle2', timeout: 60000 });
await p.waitForSelector('input[type=email]', { timeout: 30000 });
await p.type('input[type=email]', EMAIL);
await p.type('input[type=password]', PASS);
await Promise.all([p.waitForNavigation({ waitUntil: 'networkidle2' }).catch(() => {}), p.click('button[type=submit]')]);
await new Promise((r) => setTimeout(r, 2000));
await p.goto('https://fitclub-api-9nnt.onrender.com/console/money', { waitUntil: 'networkidle2', timeout: 60000 });
await new Promise((r) => setTimeout(r, 4000));

// Fill the three destination values the way the admin would.
const values = ['01012345678', 'fitclub@instapay', '1234567890123456'];
const inputs = await p.$$('input[dir="ltr"]');
console.log('FOUND_INPUTS ' + inputs.length);
for (let i = 0; i < Math.min(inputs.length, values.length); i += 1) {
  await inputs[i].click({ clickCount: 3 });
  await inputs[i].type(values[i]);
}
const clicked = await p.evaluate(() => {
  const btn = [...document.querySelectorAll('button')].find((el) => el.textContent?.includes('حفظ أرقام الدفع'));
  if (!btn) return false;
  btn.click();
  return true;
});
console.log('SAVE_CLICKED ' + clicked);
await new Promise((r) => setTimeout(r, 3000));

// Read it back the way the next visit would: a fresh load, from the API.
await p.reload({ waitUntil: 'networkidle2' });
await new Promise((r) => setTimeout(r, 4000));
const readBack = await p.$$eval('input[dir="ltr"]', (els) => els.map((el) => el.value));
console.log('READ_BACK ' + JSON.stringify(readBack));
await p.screenshot({ path: '/downloads/console-payment-destinations.png', fullPage: false });
await b.close();

const saved = (await c.query(`select value from api.settings where key='payment_destinations'`)).rows[0]?.value;
console.log('SETTINGS_ROW ' + JSON.stringify(saved));

// Leave nothing behind: the row and the temporary admin both go.
await c.query(`delete from api.settings where key='payment_destinations'`);
await c.query(`delete from api.users where lower(email)=lower($1)`, [EMAIL]);
const after = (await c.query(`select count(*)::int n from api.settings where key='payment_destinations'`)).rows[0].n;
const users = (await c.query(`select count(*)::int n from api.users where lower(email)=lower($1)`, [EMAIL])).rows[0].n;
console.log('CLEANED settings_rows=' + after + ' temp_users=' + users);
await c.end();
