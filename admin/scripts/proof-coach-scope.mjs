// Proves the console's coach scope in Postgres, not in the screen.
//
// Run: APP_SCHEMA_DIR=/path/to/app/supabase node scripts/proof-coach-scope.mjs
// Needs @electric-sql/pglite (npm i -D @electric-sql/pglite).
//
// Loads the app's real schema plus the console migrations, seeds two coaches
// with clients, then runs the console's own queries as each party: the coach
// must get only his rows, an admin route id typed by hand must return nothing,
// and admin-only tables must refuse him.
import { readFileSync } from 'node:fs';
import { PGlite } from '@electric-sql/pglite';

const APP = process.env.APP_SCHEMA_DIR ?? '/tmp/app-head/supabase';
const CONSOLE = process.env.CONSOLE_SQL_DIR ?? new URL('../supabase', import.meta.url).pathname;

const stub = `
create role anon;
create role authenticated;
create role service_role bypassrls;

create schema if not exists auth;
create table if not exists auth.users (
  id uuid primary key,
  instance_id uuid,
  aud text,
  role text,
  email text,
  encrypted_password text,
  email_confirmed_at timestamptz,
  phone text,
  phone_confirmed_at timestamptz,
  confirmation_token text,
  recovery_token text,
  email_change text,
  email_change_token_new text,
  raw_app_meta_data jsonb,
  raw_user_meta_data jsonb,
  last_sign_in_at timestamptz,
  created_at timestamptz default now(),
  updated_at timestamptz default now(),
  banned_until timestamptz,
  is_super_admin boolean,
  is_sso_user boolean default false,
  deleted_at timestamptz
);

create or replace function auth.uid() returns uuid language sql stable as $$
  select nullif(current_setting('request.jwt.claims', true)::json ->> 'sub', '')::uuid
$$;
create or replace function auth.role() returns text language sql stable as $$
  select coalesce(nullif(current_setting('request.jwt.claims', true)::json ->> 'role', ''), 'authenticated')
$$;
create or replace function auth.jwt() returns jsonb language sql stable as $$
  select coalesce(current_setting('request.jwt.claims', true)::json, '{}'::json)
$$;

-- Supabase's storage schema is not part of the app's SQL; stub the pieces the
-- storage policies touch.
create schema if not exists storage;
create table if not exists storage.buckets (id text primary key, name text, public boolean default false, file_size_limit bigint, allowed_mime_types text[]);
create table if not exists storage.objects (id uuid primary key default gen_random_uuid(), bucket_id text, name text, owner uuid);
create or replace function storage.foldername(name text) returns text[] language sql immutable as $$
  select string_to_array(name, '/')
$$;
create or replace function storage.filename(name text) returns text language sql immutable as $$
  select (string_to_array(name, '/'))[array_length(string_to_array(name, '/'), 1)]
$$;
create or replace function storage.extension(name text) returns text language sql immutable as $$
  select split_part(name, '.', 2)
$$;

-- pgcrypto is not loadable in this harness; gen_random_bytes is only used by the
-- seed's invite codes.
create or replace function gen_random_bytes(n int) returns bytea language sql as $$
  select decode(repeat('00', n), 'hex')
$$;
create or replace function gen_salt(kind text) returns text language sql as $$ select 'salt' $$;
create or replace function crypt(plain text, salt text) returns text language sql as $$ select 'hashed' $$;

grant usage on schema auth to anon, authenticated, service_role;
grant all on all tables in schema auth to service_role;
grant execute on function auth.uid() to anon, authenticated, service_role;
grant execute on function auth.role() to anon, authenticated, service_role;
grant execute on function auth.jwt() to anon, authenticated, service_role;
`;

const db = new PGlite();

let checks = 0;
let failures = 0;
function check(name, ok, detail = '') {
  checks += 1;
  if (!ok) failures += 1;
  console.log(`${ok ? 'PASS' : 'FAIL'}  ${name}${detail ? '  [' + detail + ']' : ''}`);
}

async function run(sql) {
  return db.exec(sql);
}

async function as(uid, sql) {
  await db.exec(`set role authenticated;`);
  await db.exec(`select set_config('request.jwt.claims', '${JSON.stringify({ sub: uid, role: 'authenticated' })}', false);`);
  try {
    return await db.query(sql);
  } finally {
    await db.exec(`reset role;`);
  }
}

async function asService(sql, { exec = false } = {}) {
  await db.exec(`set role service_role;`);
  try {
    return exec ? await db.exec(sql) : await db.query(sql);
  } finally {
    await db.exec(`reset role;`);
  }
}

await run(stub);

// The app's own schema, in the order its README gives.
// The demo seed in 05 references coaches the app's own signup creates, so it
// is cut out: this harness seeds its own people.
const rawSchema = readFileSync(`${APP}/schema.sql`, 'utf8');
const seedStart = rawSchema.indexOf('-- 05-seed.sql');
const seedEnd = rawSchema.indexOf('-- Exercise catalogue table + the shape a seed must have.');
const schema = (seedStart > 0 && seedEnd > seedStart
  ? rawSchema.slice(0, seedStart) + rawSchema.slice(seedEnd)
  : rawSchema)
  .replace(/create extension if not exists pgcrypto;/g, '')
  .replace(/create extension if not exists "uuid-ossp";/g, '');
try {
  await run(schema);
} catch (error) {
  console.log('schema load failed:', error.message);
  process.exit(1);
}

// Console migrations the scope leans on.
for (const file of ['16-coach-applications.sql', '18-delta-goal-profile-and-met.sql', '20-subscription-receipts.sql', '19-admin-console.sql', '21-receipt-admin-read.sql', '23-admin-people.sql', '24-notifications.sql', '25-last-seen.sql']) {
  const from = ['16-coach-applications.sql', '18-delta-goal-profile-and-met.sql', '20-subscription-receipts.sql'].includes(file)
    ? `${APP}/${file}`
    : `${CONSOLE}/${file}`;
  const sql = readFileSync(from, 'utf8');
  try {
    await run(sql);
    check(`${file} applied`, true);
  } catch (error) {
    check(`${file} applied`, false, error.message.split('\n')[0]);
    await db.exec('rollback').catch(() => {});
  }
}

// The console migrations grant only what the console needs; the seed writes as
// service_role, which in Supabase bypasses RLS and holds table privileges.
await db.exec(`
grant all on all tables in schema public to service_role;
grant all on all sequences in schema public to service_role;
grant usage on schema public to service_role;
`);

// ---------------------------------------------------------------
// Seed: admin, two coaches, three clients (two on coach A, one on B)
// ---------------------------------------------------------------
const ids = {
  admin: '99999999-9999-9999-9999-999999999901',
  coachA: '11111111-1111-1111-1111-111111111101',
  coachB: '11111111-1111-1111-1111-111111111102',
  clientA1: '22222222-2222-2222-2222-222222222201',
  clientA2: '22222222-2222-2222-2222-222222222202',
  clientB1: '22222222-2222-2222-2222-222222222203',
};

try {
await asService(`
insert into auth.users (id, email) values
  ('${ids.admin}', 'admin@example.com'),
  ('${ids.coachA}', 'coach.a@example.com'),
  ('${ids.coachB}', 'coach.b@example.com'),
  ('${ids.clientA1}', 'client.a1@example.com'),
  ('${ids.clientA2}', 'client.a2@example.com'),
  ('${ids.clientB1}', 'client.b1@example.com');

-- The app's new-user trigger already wrote these rows; set the role and name.
insert into public.profiles (id, role, full_name) values
  ('${ids.admin}', 'admin', 'Admin'),
  ('${ids.coachA}', 'coach', 'Coach A'),
  ('${ids.coachB}', 'coach', 'Coach B'),
  ('${ids.clientA1}', 'client', 'Client A1'),
  ('${ids.clientA2}', 'client', 'Client A2'),
  ('${ids.clientB1}', 'client', 'Client B1')
on conflict (id) do update set role = excluded.role, full_name = excluded.full_name;

insert into public.coaches (id, display_name, headline) values
  ('${ids.coachA}', 'Coach A', 'headline A'),
  ('${ids.coachB}', 'Coach B', 'headline B');

insert into public.plans (id, coach_id, name, price_cents, currency) values
  ('33333333-3333-3333-3333-333333333301', '${ids.coachA}', 'Starter', 60000, 'EGP'),
  ('33333333-3333-3333-3333-333333333302', '${ids.coachB}', 'Pro', 150000, 'EGP');

insert into public.subscriptions (id, client_id, coach_id, plan_id, status, started_at, current_period_end) values
  ('44444444-4444-4444-4444-444444444401', '${ids.clientA1}', '${ids.coachA}', '33333333-3333-3333-3333-333333333301', 'active', now(), now() + interval '30 days'),
  ('44444444-4444-4444-4444-444444444402', '${ids.clientA2}', '${ids.coachA}', '33333333-3333-3333-3333-333333333301', 'active', now(), now() + interval '30 days'),
  ('44444444-4444-4444-4444-444444444403', '${ids.clientB1}', '${ids.coachB}', '33333333-3333-3333-3333-333333333302', 'active', now(), now() + interval '30 days');

insert into public.payments (id, subscription_id, paymob_order_id, amount_cents, currency, status) values
  ('55555555-5555-5555-5555-555555555501', '44444444-4444-4444-4444-444444444401', 'order-a1', 60000, 'EGP', 'paid'),
  ('55555555-5555-5555-5555-555555555502', '44444444-4444-4444-4444-444444444402', 'order-a2', 60000, 'EGP', 'paid'),
  ('55555555-5555-5555-5555-555555555503', '44444444-4444-4444-4444-444444444403', 'order-b1', 150000, 'EGP', 'paid');
`, { exec: true });
} catch (error) {
  console.log('seed failed:', error.message.split('\n')[0]);
  process.exit(1);
}

// ---------------------------------------------------------------
// The console's own queries, verbatim in shape (src/data/*.ts)
// ---------------------------------------------------------------

// clients.ts: profiles where role = 'client', newest first, no coach filter sent.
const coachClients = await as(ids.coachA, `select id, full_name from public.profiles where role = 'client' order by created_at desc`);
const coachClientIds = coachClients.rows.map((r) => r.id).sort();
check('coach A clients list = his two only', JSON.stringify(coachClientIds) === JSON.stringify([ids.clientA1, ids.clientA2].sort()), coachClientIds.join(','));

const adminClients = await as(ids.admin, `select id from public.profiles where role = 'client'`);
check('admin clients list = all three', adminClients.rows.length === 3, String(adminClients.rows.length));

// subscriptions.ts: every subscription the account may see, no role filter.
const coachSubs = await as(ids.coachA, `select id, client_id, coach_id from public.subscriptions order by created_at desc`);
check('coach A subscriptions = his two', coachSubs.rows.length === 2 && coachSubs.rows.every((r) => r.coach_id === ids.coachA), String(coachSubs.rows.length));

const adminSubs = await as(ids.admin, `select id from public.subscriptions`);
check('admin subscriptions = all three', adminSubs.rows.length === 3, String(adminSubs.rows.length));

// coachMoney: payments joined to his subscriptions.
const coachPayments = await as(
  ids.coachA,
  `select p.id, p.amount_cents from public.payments p join public.subscriptions s on s.id = p.subscription_id`,
);
check('coach A payments = his two', coachPayments.rows.length === 2, String(coachPayments.rows.length));

// Hand-edited URL: coach A opens coach B's id.
// The coach card is marketplace data: the app itself shows it to any signed-in
// account so a client can browse coaches. The console's coach route is therefore
// readable by id; what must not follow is his people or his money, which the
// checks below cover.
const otherCoach = await as(ids.coachA, `select id, display_name, headline from public.coaches where id = '${ids.coachB}'`);
check("coach A reading coach B's public card is marketplace data only", otherCoach.rows.length === 1 && otherCoach.rows[0].display_name === 'Coach B', JSON.stringify(otherCoach.rows));

const otherClientsOfB = await as(ids.coachA, `select id from public.profiles where role = 'client' and id = '${ids.clientB1}'`);
check("coach A gets none of coach B's clients", otherClientsOfB.rows.length === 0, String(otherClientsOfB.rows.length));

const bSubs = await as(ids.coachA, `select id from public.subscriptions where coach_id = '${ids.coachB}'`);
check("coach A gets none of coach B's subscriptions", bSubs.rows.length === 0, String(bSubs.rows.length));

const otherClient = await as(ids.coachA, `select id, full_name from public.profiles where id = '${ids.clientB1}'`);
check("coach A opening coach B's client id gets nothing", otherClient.rows.length === 0, String(otherClient.rows.length));

const otherSub = await as(ids.coachA, `select id from public.subscriptions where id = '44444444-4444-4444-4444-444444444403'`);
check("coach A opening coach B's subscription id gets nothing", otherSub.rows.length === 0, String(otherSub.rows.length));

const otherPayment = await as(ids.coachA, `select id from public.payments where id = '55555555-5555-5555-5555-555555555503'`);
check("coach A opening coach B's payment id gets nothing", otherPayment.rows.length === 0, String(otherPayment.rows.length));

// Admin-only surfaces the console links in the sidebar.
for (const [label, sql] of [
  ['platform settings readable', `select * from public.platform_settings`],
  ['admin_accounts rpc', `select * from public.admin_accounts(null, null, null, 20, 0)`],
  ['admin can read announcements', `select id from public.notifications`],
]) {
  let denied = false;
  let detail = '';
  try {
    const result = await as(ids.coachA, sql);
    detail = `rows=${result.rows.length}`;
    // readable is fine only if it returns nothing; the point is it is not an admin surface for him
    denied = result.rows.length === 0;
  } catch (error) {
    denied = true;
    detail = error.message.split('\n')[0];
  }
  check(`coach A blocked on: ${label}`, denied, detail);
}

// The same admin surfaces work for the admin.
for (const [label, sql] of [
  ['platform settings', `select * from public.platform_settings`],
  ['admin_accounts rpc', `select * from public.admin_accounts(null, null, null, 20, 0)`],
]) {
  let ok = false;
  let detail = '';
  try {
    const result = await as(ids.admin, sql);
    ok = result.rows.length > 0;
    detail = `rows=${result.rows.length}`;
  } catch (error) {
    detail = error.message.split('\n')[0];
  }
  check(`admin reads: ${label}`, ok, detail);
}

// A coach cannot write a notification row as an announcement (admin send path).
let insertDenied = false;
let insertDetail = '';
try {
  await as(
    ids.coachA,
    `insert into public.notifications (user_id, kind, title, body) values ('${ids.clientA1}', 'announcement', null, 'hello')`,
  );
} catch (error) {
  insertDenied = true;
  insertDetail = error.message.split('\n')[0];
}
check('coach A cannot insert an announcement', insertDenied, insertDetail);

console.log(`\n${checks - failures}/${checks} checks pass`);
process.exit(failures === 0 ? 0 : 1);
