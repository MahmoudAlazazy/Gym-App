-- A project that already ran schema.sql: the old meal_photos shape, the helper
-- functions 13-meals relies on, and the storage scaffolding. Scratch only.

do $$
begin
  if not exists (select 1 from pg_roles where rolname = 'anon') then create role anon nologin; end if;
  if not exists (select 1 from pg_roles where rolname = 'authenticated') then create role authenticated nologin; end if;
  if not exists (select 1 from pg_roles where rolname = 'service_role') then create role service_role nologin; end if;
end $$;

create schema if not exists auth;
create schema if not exists storage;

create table if not exists auth.users (id uuid primary key, email text);

create or replace function auth.uid()
returns uuid language sql stable as $$
  select nullif(current_setting('request.jwt.claim.sub', true), '')::uuid;
$$;

create or replace function auth.role()
returns text language sql stable as $$
  select coalesce(nullif(current_setting('request.jwt.claim.role', true), ''), 'anon');
$$;

create table if not exists storage.buckets (
  id text primary key,
  name text not null,
  public boolean not null default false
);

create table if not exists storage.objects (
  id uuid primary key default gen_random_uuid(),
  bucket_id text,
  name text,
  owner uuid
);

create or replace function storage.foldername(p_name text)
returns text[] language sql immutable as $$
  select (string_to_array(p_name, '/'))[1:array_length(string_to_array(p_name, '/'), 1) - 1];
$$;

create table if not exists public.profiles (
  id uuid primary key,
  role text not null default 'client',
  full_name text,
  created_at timestamptz not null default now()
);

create table if not exists public.coaches (
  id uuid primary key references public.profiles (id),
  display_name text
);

-- shape as schema.sql has it: both foreign keys cascade, so deleting a coach
-- takes his subscriptions with him. plan_id is left out: no plans table here.
create table if not exists public.subscriptions (
  id uuid primary key default gen_random_uuid(),
  client_id uuid not null references public.profiles (id) on delete cascade,
  coach_id uuid not null references public.coaches (id) on delete cascade,
  status text not null default 'pending'
    check (status in ('pending','active','past_due','canceled','expired')),
  started_at timestamptz,
  current_period_end timestamptz,
  created_at timestamptz not null default now()
);

create unique index if not exists one_active_subscription_per_client
  on public.subscriptions (client_id) where status = 'active';

create or replace function public.is_my_client(p uuid)
returns boolean language sql stable security definer
set search_path = public, pg_temp as $$
  select exists (
    select 1 from public.subscriptions s
     where s.client_id = p and s.coach_id = auth.uid() and s.status = 'active'
  );
$$;

-- the shape schema.sql creates today
create table if not exists public.meal_photos (
  id           uuid primary key default gen_random_uuid(),
  client_id    uuid not null references public.profiles (id) on delete cascade,
  coach_id     uuid not null references public.coaches (id) on delete cascade,
  storage_path text not null,
  meal_type    text not null default 'lunch'
                 check (meal_type in ('breakfast','lunch','dinner','snack')),
  note         text,
  calories     int check (calories >= 0),
  taken_at     timestamptz not null default now(),
  created_at   timestamptz not null default now()
);

create index if not exists meal_photos_client_idx on public.meal_photos (client_id, created_at desc);
create index if not exists meal_photos_coach_idx  on public.meal_photos (coach_id, created_at desc);

alter table public.profiles      enable row level security;
alter table public.coaches       enable row level security;
alter table public.subscriptions enable row level security;
alter table public.meal_photos   enable row level security;

grant usage on schema public, storage to anon, authenticated;
grant select on public.profiles, public.coaches, public.subscriptions to authenticated;
grant select, insert, update, delete on public.meal_photos to authenticated;
grant select, insert on storage.objects to authenticated;
grant select on storage.buckets to authenticated;

insert into auth.users (id, email) values
  ('00000000-0000-0000-0000-0000000000c1', 'coach@example.com'),
  ('00000000-0000-0000-0000-0000000000d1', 'client@example.com')
on conflict do nothing;

insert into public.profiles (id, role, full_name) values
  ('00000000-0000-0000-0000-0000000000c1', 'coach', 'Coach One'),
  ('00000000-0000-0000-0000-0000000000d1', 'client', 'Client One')
on conflict do nothing;

insert into public.coaches (id, display_name) values ('00000000-0000-0000-0000-0000000000c1', 'Coach One')
on conflict do nothing;

insert into public.subscriptions (client_id, coach_id, status)
values ('00000000-0000-0000-0000-0000000000d1', '00000000-0000-0000-0000-0000000000c1', 'active')
on conflict do nothing;

insert into public.meal_photos (client_id, coach_id, storage_path, meal_type, note, calories)
values ('00000000-0000-0000-0000-0000000000d1', '00000000-0000-0000-0000-0000000000c1',
        '00000000-0000-0000-0000-0000000000d1/old-photo.jpg', 'dinner', 'old note', 640)
on conflict do nothing;
