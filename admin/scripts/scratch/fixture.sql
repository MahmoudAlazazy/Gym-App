-- The smallest project that looks like the real one to 19-admin-console.sql:
-- the roles, the auth helpers, the storage schema, the app tables the file
-- touches, the policies it assumes are already there, and a handful of rows so
-- the admin policies can be exercised. Scratch only; never run on a real project.

-- gen_random_uuid() is core in PostgreSQL 13 and later, so no extension is needed.
do $$
begin
  if not exists (select 1 from pg_roles where rolname = 'anon') then create role anon nologin; end if;
  if not exists (select 1 from pg_roles where rolname = 'authenticated') then create role authenticated nologin; end if;
  if not exists (select 1 from pg_roles where rolname = 'service_role') then create role service_role nologin; end if;
end $$;

create schema if not exists auth;
create schema if not exists storage;

create table if not exists auth.users (
  id    uuid primary key,
  email text
);

create or replace function auth.uid()
returns uuid language sql stable as $$
  select nullif(current_setting('request.jwt.claim.sub', true), '')::uuid;
$$;

create or replace function auth.role()
returns text language sql stable as $$
  select coalesce(nullif(current_setting('request.jwt.claim.role', true), ''), 'anon');
$$;

create table if not exists storage.objects (
  id        uuid primary key default gen_random_uuid(),
  bucket_id text,
  name      text,
  owner     uuid
);

-- App tables, columns only as far as the delta and its policies reach.
create table if not exists public.profiles (
  id uuid primary key,
  role text not null default 'client',
  full_name text,
  phone text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.coaches (
  id uuid primary key references public.profiles (id),
  display_name text, headline text, bio text, specialty text, city text,
  years_experience int, rating numeric(2,1) not null default 5.0,
  reviews_count int not null default 0, clients_count int not null default 0,
  is_listed boolean not null default true, specialities text[] not null default '{}',
  verification_path text, applied_at timestamptz
);

create table if not exists public.plans (
  id uuid primary key default gen_random_uuid(),
  coach_id uuid references public.coaches (id),
  name text, price_cents int, currency text default 'EGP', interval_months int default 1,
  is_active boolean default true
);

create table if not exists public.subscriptions (
  id uuid primary key default gen_random_uuid(),
  client_id uuid references public.profiles (id),
  coach_id uuid references public.coaches (id),
  plan_id uuid references public.plans (id),
  status text not null default 'pending',
  created_at timestamptz not null default now()
);

create table if not exists public.payments (
  id uuid primary key default gen_random_uuid(),
  subscription_id uuid references public.subscriptions (id),
  amount_cents int, currency text, status text not null default 'pending',
  created_at timestamptz not null default now()
);

create table if not exists public.coach_applications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references public.profiles (id),
  full_name text, email text, phone text, date_of_birth date, country text,
  specialities text[] not null default '{}', years_experience int,
  certifications text, bio text, verification_path text,
  status text not null default 'draft',
  submitted_at timestamptz, reviewed_at timestamptz, reviewed_by uuid,
  review_note text, created_at timestamptz not null default now()
);

create table if not exists public.client_goal_profiles (
  id uuid primary key default gen_random_uuid(),
  client_id uuid references public.profiles (id),
  goal text not null,
  created_at timestamptz not null default now()
);

create or replace view public.current_goal_profile
with (security_invoker = true) as
select client_id, goal, created_at from public.client_goal_profiles;

-- RLS on, as on the real project. The delta refuses to widen access otherwise.
alter table public.profiles enable row level security;
alter table public.coaches enable row level security;
alter table public.subscriptions enable row level security;
alter table public.payments enable row level security;
alter table public.coach_applications enable row level security;
alter table public.client_goal_profiles enable row level security;
alter table storage.objects enable row level security;

-- The party-only policies the admin policies sit beside, so a negative test
-- proves the new ones add access without removing any.
create policy subscriptions_select_party on public.subscriptions
  for select to authenticated
  using (client_id = auth.uid() or coach_id = auth.uid());

create policy payments_select_party on public.payments
  for select to authenticated
  using (exists (
    select 1 from public.subscriptions s
     where s.id = subscription_id
       and (s.client_id = auth.uid() or s.coach_id = auth.uid())
  ));

create policy coach_docs_read_own on storage.objects
  for select to authenticated
  using (bucket_id = 'coach-docs' and owner = auth.uid());

grant usage on schema public, storage to anon, authenticated;
grant select on public.profiles, public.coaches, public.plans, public.subscriptions,
  public.payments, public.coach_applications, public.client_goal_profiles to authenticated;
grant select on public.current_goal_profile to authenticated;
grant select on storage.objects to authenticated;

-- Rows: one admin, one coach, one client, a paid payment, a pending application
-- with a receipt in the bucket, and a client goal.
insert into auth.users (id, email) values
  ('00000000-0000-0000-0000-0000000000a1', 'owner@example.com'),
  ('00000000-0000-0000-0000-0000000000c1', 'coach@example.com'),
  ('00000000-0000-0000-0000-0000000000d1', 'client@example.com')
on conflict do nothing;

insert into public.profiles (id, role, full_name, phone) values
  ('00000000-0000-0000-0000-0000000000a1', 'admin', 'Owner', '+201023117751'),
  ('00000000-0000-0000-0000-0000000000c1', 'coach', 'Coach One', null),
  ('00000000-0000-0000-0000-0000000000d1', 'client', 'Client One', null)
on conflict do nothing;

insert into public.coaches (id, display_name, is_listed, clients_count)
values ('00000000-0000-0000-0000-0000000000c1', 'Coach One', true, 1)
on conflict do nothing;

insert into public.plans (id, coach_id, name, price_cents)
values ('00000000-0000-0000-0000-0000000000e1', '00000000-0000-0000-0000-0000000000c1', 'Pro', 150000)
on conflict do nothing;

insert into public.subscriptions (id, client_id, coach_id, plan_id, status)
values ('00000000-0000-0000-0000-0000000000f1',
        '00000000-0000-0000-0000-0000000000d1',
        '00000000-0000-0000-0000-0000000000c1',
        '00000000-0000-0000-0000-0000000000e1', 'active')
on conflict do nothing;

insert into public.payments (subscription_id, amount_cents, currency, status)
values ('00000000-0000-0000-0000-0000000000f1', 150000, 'EGP', 'paid')
on conflict do nothing;

-- A second client with his own payment, so "the admin sees more than the
-- client" is a real difference and not a coincidence.
insert into auth.users (id, email) values
  ('00000000-0000-0000-0000-0000000000d2', 'client2@example.com')
on conflict do nothing;

insert into public.profiles (id, role, full_name) values
  ('00000000-0000-0000-0000-0000000000d2', 'client', 'Client Two')
on conflict do nothing;

insert into public.subscriptions (id, client_id, coach_id, plan_id, status)
values ('00000000-0000-0000-0000-0000000000f2',
        '00000000-0000-0000-0000-0000000000d2',
        '00000000-0000-0000-0000-0000000000c1',
        '00000000-0000-0000-0000-0000000000e1', 'active')
on conflict do nothing;

insert into public.payments (subscription_id, amount_cents, currency, status)
values ('00000000-0000-0000-0000-0000000000f2', 150000, 'EGP', 'paid')
on conflict do nothing;

insert into public.coach_applications
  (id, user_id, full_name, email, specialities, years_experience, bio, verification_path, status, submitted_at)
values
  ('00000000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000d1',
   'Applicant One', 'applicant@example.com', array['Strength'], 6,
   'Six years coaching.', '00000000-0000-0000-0000-0000000000d1/1765590000000000.jpg',
   'pending', now())
on conflict do nothing;

insert into public.client_goal_profiles (client_id, goal)
values ('00000000-0000-0000-0000-0000000000d1', 'build_muscle')
on conflict do nothing;

insert into storage.objects (bucket_id, name, owner) values
  ('coach-docs', '00000000-0000-0000-0000-0000000000d1/1765590000000000.jpg', '00000000-0000-0000-0000-0000000000d1')
on conflict do nothing;
