-- ============================================================
-- Gym / coach app - complete schema
-- Paste this whole file into the Supabase SQL editor and run it once.
-- Then run supabase/seed_exercises.sql (the exercise catalogue).
--
-- Order inside this file is dependency order; do not rearrange it.
-- Every statement is guarded, so running it a second time is harmless
-- except for the demo seed in 05, which is keyed on fixed ids.
--
-- Files included, in order:
--   1. 01-schema.sql                      Tables, foreign keys, indexes.
--   2. 02-functions-triggers.sql          Functions and triggers (updated_at, new-user hook, helpers).
--   3. 17-client-goal-profiles.sql       The questionnaire answers, one row per answer set, newest current.
--   4. 03-rls.sql                         Row level security for the milestone-1 tables.
--   5. 04-storage.sql                     Storage buckets and their policies.
--   6. 05-seed.sql                        Demo coaches, plans, workouts and one assignment. Idempotent by id.
--   7. 09-exercise-catalogue.sql          exercise_catalogue table and its read-only policy.
--   8. 11-coach-authoring.sql             Coach authoring: catalogue links, training_programs, program_days, assignment send, per-exercise client status.
-- ============================================================


-- ============================================================
-- 01-schema.sql
-- Tables, foreign keys, indexes.
-- ============================================================

-- ============================================================
-- 01-schema.sql
-- Gym / coach app -- Milestone 1: tables, foreign keys, indexes
-- Run this FIRST in the Supabase SQL editor.
-- Every statement is guarded, so re-running it is harmless.
-- ============================================================

create extension if not exists pgcrypto;

-- ------------------------------------------------------------
-- profiles: one row per auth user. role decides client or coach.
-- ------------------------------------------------------------
create table if not exists public.profiles (
  id          uuid primary key references auth.users (id) on delete cascade,
  role        text not null default 'client' check (role in ('client','coach','admin')),
  full_name   text,
  phone       text,
  avatar_url  text,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);

-- ------------------------------------------------------------
-- coaches: the public side of a coach profile (marketplace card)
-- ------------------------------------------------------------
create table if not exists public.coaches (
  id               uuid primary key references public.profiles (id) on delete cascade,
  headline         text,
  bio              text,
  specialty        text,
  city             text,
  years_experience int check (years_experience >= 0),
  rating           numeric(2,1) not null default 5.0 check (rating >= 0 and rating <= 5),
  reviews_count    int not null default 0,
  clients_count    int not null default 0,
  cover_url        text,
  is_listed        boolean not null default true,
  created_at       timestamptz not null default now(),
  updated_at       timestamptz not null default now()
);

-- ------------------------------------------------------------
-- plans: what a client can subscribe to for one coach
-- ------------------------------------------------------------
create table if not exists public.plans (
  id                 uuid primary key default gen_random_uuid(),
  coach_id           uuid not null references public.coaches (id) on delete cascade,
  name               text not null,
  description        text,
  price_cents        int  not null check (price_cents >= 0),
  currency           text not null default 'EGP',
  interval_months    int  not null default 1 check (interval_months in (1,3,6,12)),
  sessions_per_month int,
  features           text[] not null default '{}',
  is_active          boolean not null default true,
  sort_order         int not null default 0,
  created_at         timestamptz not null default now(),
  unique (coach_id, name)
);

-- ------------------------------------------------------------
-- subscriptions: one client -> one coach at a time
-- status flips to active only by the Paymob webhook (service role)
-- ------------------------------------------------------------
create table if not exists public.subscriptions (
  id                 uuid primary key default gen_random_uuid(),
  client_id          uuid not null references public.profiles (id) on delete cascade,
  coach_id           uuid not null references public.coaches (id) on delete cascade,
  plan_id            uuid not null references public.plans (id) on delete restrict,
  status             text not null default 'pending'
                       check (status in ('pending','active','past_due','canceled','expired')),
  started_at         timestamptz,
  current_period_end timestamptz,
  canceled_at        timestamptz,
  paymob_order_id    text,
  created_at         timestamptz not null default now(),
  updated_at         timestamptz not null default now(),
  constraint no_self_subscription check (client_id <> coach_id)
);

-- a client can hold only one active subscription
create unique index if not exists one_active_subscription_per_client
  on public.subscriptions (client_id) where status = 'active';

create index if not exists subscriptions_client_idx on public.subscriptions (client_id, status);
create index if not exists subscriptions_coach_idx  on public.subscriptions (coach_id, status);
create index if not exists subscriptions_order_idx  on public.subscriptions (paymob_order_id);

-- ------------------------------------------------------------
-- workouts: a session template owned by a coach
-- ------------------------------------------------------------
create table if not exists public.workouts (
  id               uuid primary key default gen_random_uuid(),
  coach_id         uuid not null references public.coaches (id) on delete cascade,
  title            text not null,
  description      text,
  level            text not null default 'intermediate'
                     check (level in ('beginner','intermediate','advanced')),
  duration_minutes int check (duration_minutes > 0),
  cover_url        text,
  is_template      boolean not null default true,
  created_at       timestamptz not null default now(),
  updated_at       timestamptz not null default now()
);

create index if not exists workouts_coach_idx on public.workouts (coach_id);

create table if not exists public.workout_exercises (
  id            uuid primary key default gen_random_uuid(),
  workout_id    uuid not null references public.workouts (id) on delete cascade,
  name          text not null,
  sets          int  not null default 3 check (sets > 0),
  reps          text not null default '10',
  rest_seconds  int  not null default 60 check (rest_seconds >= 0),
  target_muscle text,
  video_url     text,
  notes         text,
  position_index int not null default 0,
  created_at    timestamptz not null default now()
);

create index if not exists workout_exercises_workout_idx
  on public.workout_exercises (workout_id, position_index);

-- ------------------------------------------------------------
-- workout_assignments: which workout a client does on which day
-- ------------------------------------------------------------
create table if not exists public.workout_assignments (
  id            uuid primary key default gen_random_uuid(),
  workout_id    uuid not null references public.workouts (id) on delete cascade,
  client_id     uuid not null references public.profiles (id) on delete cascade,
  coach_id      uuid not null references public.coaches (id) on delete cascade,
  scheduled_for date not null default current_date,
  status        text not null default 'scheduled'
                  check (status in ('scheduled','in_progress','done','skipped')),
  created_at    timestamptz not null default now(),
  unique (client_id, workout_id, scheduled_for)
);

create index if not exists assignments_client_day_idx
  on public.workout_assignments (client_id, scheduled_for desc);
create index if not exists assignments_coach_idx
  on public.workout_assignments (coach_id, scheduled_for desc);

-- ------------------------------------------------------------
-- workout_logs: what the client actually lifted
-- ------------------------------------------------------------
create table if not exists public.workout_logs (
  id            uuid primary key default gen_random_uuid(),
  assignment_id uuid not null references public.workout_assignments (id) on delete cascade,
  exercise_id   uuid references public.workout_exercises (id) on delete set null,
  client_id     uuid not null references public.profiles (id) on delete cascade,
  set_number    int  not null check (set_number > 0),
  reps          int  check (reps >= 0),
  weight_kg     numeric(6,2) check (weight_kg >= 0),
  rpe           int check (rpe between 1 and 10),
  completed_at  timestamptz not null default now()
);

create index if not exists workout_logs_assignment_idx on public.workout_logs (assignment_id);
create index if not exists workout_logs_client_idx     on public.workout_logs (client_id, completed_at desc);

-- ------------------------------------------------------------
-- meal_photos / workout_clips: the two "send to coach" flows
-- the file itself lives in Storage; this row holds the path
-- ------------------------------------------------------------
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

create table if not exists public.workout_clips (
  id               uuid primary key default gen_random_uuid(),
  client_id        uuid not null references public.profiles (id) on delete cascade,
  coach_id         uuid not null references public.coaches (id) on delete cascade,
  storage_path     text not null,
  exercise_name    text,
  duration_seconds int check (duration_seconds >= 0),
  note             text,
  recorded_at      timestamptz not null default now(),
  created_at       timestamptz not null default now()
);

create index if not exists workout_clips_client_idx on public.workout_clips (client_id, created_at desc);
create index if not exists workout_clips_coach_idx  on public.workout_clips (coach_id, created_at desc);

-- ------------------------------------------------------------
-- coach_replies: the coach's answer on a meal photo or a clip
-- exactly one target per row
-- ------------------------------------------------------------
create table if not exists public.coach_replies (
  id              uuid primary key default gen_random_uuid(),
  coach_id        uuid not null references public.coaches (id) on delete cascade,
  client_id       uuid not null references public.profiles (id) on delete cascade,
  meal_photo_id   uuid references public.meal_photos (id) on delete cascade,
  workout_clip_id uuid references public.workout_clips (id) on delete cascade,
  body            text not null check (length(trim(body)) > 0),
  created_at      timestamptz not null default now(),
  constraint one_reply_target check (num_nonnulls(meal_photo_id, workout_clip_id) = 1)
);

create index if not exists coach_replies_meal_idx on public.coach_replies (meal_photo_id);
create index if not exists coach_replies_clip_idx on public.coach_replies (workout_clip_id);
create index if not exists coach_replies_client_idx on public.coach_replies (client_id, created_at desc);

-- ------------------------------------------------------------
-- chat_messages: one thread per (client, coach) pair
-- ------------------------------------------------------------
create table if not exists public.chat_messages (
  id              uuid primary key default gen_random_uuid(),
  client_id       uuid not null references public.profiles (id) on delete cascade,
  coach_id        uuid not null references public.coaches (id) on delete cascade,
  sender_id       uuid not null references public.profiles (id) on delete cascade,
  body            text,
  attachment_path text,
  attachment_type text check (attachment_type in ('image','video')),
  created_at      timestamptz not null default now(),
  read_at         timestamptz,
  constraint sender_is_party check (sender_id = client_id or sender_id = coach_id),
  constraint body_or_attachment check (body is not null or attachment_path is not null)
);

create index if not exists chat_thread_idx
  on public.chat_messages (client_id, coach_id, created_at desc);
create index if not exists chat_coach_inbox_idx
  on public.chat_messages (coach_id, created_at desc);

-- ------------------------------------------------------------
-- payments: one row per Paymob transaction (webhook writes it)
-- ------------------------------------------------------------
create table if not exists public.payments (
  id                      uuid primary key default gen_random_uuid(),
  subscription_id         uuid references public.subscriptions (id) on delete set null,
  paymob_order_id         text unique,
  paymob_transaction_id   text unique,
  amount_cents            int,
  currency                text,
  status                  text not null default 'pending'
                            check (status in ('pending','paid','failed','refunded')),
  raw                     jsonb,
  created_at              timestamptz not null default now()
);

create index if not exists payments_subscription_idx on public.payments (subscription_id);

-- ------------------------------------------------------------
-- push_tokens: device tokens for the notification stub
-- ------------------------------------------------------------
create table if not exists public.push_tokens (
  id         uuid primary key default gen_random_uuid(),
  profile_id uuid not null references public.profiles (id) on delete cascade,
  token      text not null,
  platform   text not null check (platform in ('ios','android')),
  updated_at timestamptz not null default now(),
  unique (profile_id, token)
);

-- ============================================================
-- 02-functions-triggers.sql
-- Functions and triggers (updated_at, new-user hook, helpers).
-- ============================================================

-- ============================================================
-- 02-functions-triggers.sql
-- Run this SECOND, after 01-schema.sql.
-- Creates: updated_at triggers, the signup trigger that builds
-- profiles (+ a coaches row when role = coach), the helper
-- functions used by RLS, and the subscription period/counter logic.
-- ============================================================

-- ------------------------------------------------------------
-- updated_at
-- ------------------------------------------------------------
create or replace function public.touch_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at := now();
  return new;
end $$;

drop trigger if exists profiles_touch on public.profiles;
create trigger profiles_touch before update on public.profiles
  for each row execute function public.touch_updated_at();

drop trigger if exists coaches_touch on public.coaches;
create trigger coaches_touch before update on public.coaches
  for each row execute function public.touch_updated_at();

drop trigger if exists workouts_touch on public.workouts;
create trigger workouts_touch before update on public.workouts
  for each row execute function public.touch_updated_at();

drop trigger if exists subscriptions_touch on public.subscriptions;
create trigger subscriptions_touch before update on public.subscriptions
  for each row execute function public.touch_updated_at();

-- ------------------------------------------------------------
-- signup: auth.users -> profiles (+ coaches)
-- The app sends {"data": {"role": "coach", "full_name": "..."}} on signUp
-- ------------------------------------------------------------
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_name  text := coalesce(new.raw_user_meta_data ->> 'full_name',
                           new.raw_user_meta_data ->> 'name');
  v_phone text := coalesce(new.raw_user_meta_data ->> 'phone', new.phone);
begin
  -- Role is never read from user metadata: a sign-up call controls that, and a
  -- client must not be able to make himself a coach. New accounts are clients;
  -- a coach is promoted with public.promote_to_coach() by the service role.
  insert into public.profiles (id, role, full_name, phone)
  values (new.id, 'client', v_name, v_phone)
  on conflict (id) do nothing;

  return new;
end $$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- ------------------------------------------------------------
-- RLS helpers.
-- All security definer + fixed search_path so a policy can read
-- subscriptions/profiles without re-entering RLS (no recursion).
-- ------------------------------------------------------------
create or replace function public.my_role()
returns text
language sql stable security definer
set search_path = public, pg_temp
as $$
  select role from public.profiles where id = auth.uid();
$$;

create or replace function public.my_coach_id()
returns uuid
language sql stable security definer
set search_path = public, pg_temp
as $$
  select s.coach_id
  from public.subscriptions s
  where s.client_id = auth.uid()
    and s.status = 'active'
  order by s.started_at desc nulls last
  limit 1;
$$;

create or replace function public.is_my_coach(p uuid)
returns boolean
language sql stable security definer
set search_path = public, pg_temp
as $$
  select exists (
    select 1 from public.subscriptions s
    where s.client_id = auth.uid()
      and s.coach_id = p
      and s.status = 'active'
  );
$$;

create or replace function public.is_my_client(p uuid)
returns boolean
language sql stable security definer
set search_path = public, pg_temp
as $$
  select exists (
    select 1 from public.subscriptions s
    where s.client_id = p
      and s.coach_id = auth.uid()
      and s.status = 'active'
  );
$$;

create or replace function public.can_view_profile(p uuid)
returns boolean
language sql stable security definer
set search_path = public, pg_temp
as $$
  select p = auth.uid()
      or public.is_my_coach(p)
      or public.is_my_client(p);
$$;

create or replace function public.can_view_workout(w uuid)
returns boolean
language sql stable security definer
set search_path = public, pg_temp
as $$
  select exists (
    select 1 from public.workouts wk
    where wk.id = w
      and (wk.coach_id = auth.uid() or wk.coach_id = public.my_coach_id())
  ) or exists (
    select 1 from public.workout_assignments a
    where a.workout_id = w and a.client_id = auth.uid()
  );
$$;

-- ------------------------------------------------------------
-- subscription period + coach client counter
-- The period is filled in the moment a row becomes active, so the
-- webhook only has to set status = 'active'.
-- ------------------------------------------------------------
create or replace function public.subscription_set_period()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_months int;
begin
  if new.status = 'active' and (tg_op = 'INSERT' or old.status is distinct from 'active') then
    select p.interval_months into v_months from public.plans p where p.id = new.plan_id;
    new.started_at := coalesce(new.started_at, now());
    new.current_period_end := coalesce(
      new.current_period_end,
      new.started_at + make_interval(months => coalesce(v_months, 1))
    );
    new.canceled_at := null;
  end if;
  return new;
end $$;

drop trigger if exists subscriptions_set_period on public.subscriptions;
create trigger subscriptions_set_period
  before insert or update on public.subscriptions
  for each row execute function public.subscription_set_period();

create or replace function public.subscription_count_clients()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  if tg_op = 'INSERT' then
    if new.status = 'active' then
      update public.coaches set clients_count = clients_count + 1 where id = new.coach_id;
    end if;
    return new;
  end if;

  if tg_op = 'UPDATE' then
    if old.status is distinct from 'active' and new.status = 'active' then
      update public.coaches set clients_count = clients_count + 1 where id = new.coach_id;
    elsif old.status = 'active' and new.status is distinct from 'active' then
      update public.coaches set clients_count = greatest(clients_count - 1, 0) where id = old.coach_id;
    end if;
    return new;
  end if;

  if tg_op = 'DELETE' then
    if old.status = 'active' then
      update public.coaches set clients_count = greatest(clients_count - 1, 0) where id = old.coach_id;
    end if;
    return old;
  end if;

  return null;
end $$;

drop trigger if exists subscriptions_count_clients on public.subscriptions;
create trigger subscriptions_count_clients
  after insert or update or delete on public.subscriptions
  for each row execute function public.subscription_count_clients();

-- ------------------------------------------------------------
-- client-side cancel, so the app never needs UPDATE on status
-- ------------------------------------------------------------
create or replace function public.cancel_my_subscription()
returns public.subscriptions
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_row public.subscriptions;
begin
  update public.subscriptions
     set status = 'canceled',
         canceled_at = now()
   where client_id = auth.uid()
     and status in ('active', 'pending')
  returning * into v_row;

  if v_row.id is null then
    raise exception 'no active subscription for this user';
  end if;

  return v_row;
end $$;

-- ------------------------------------------------------------
-- keep the two "send to coach" tables honest about the coach
-- ------------------------------------------------------------
create or replace function public.fill_coach_from_subscription()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_coach uuid;
begin
  if new.coach_id is null then
    select public.my_coach_id() into v_coach;
    if v_coach is null then
      raise exception 'client has no active subscription';
    end if;
    new.coach_id := v_coach;
  end if;
  return new;
end $$;

drop trigger if exists meal_photos_fill_coach on public.meal_photos;
create trigger meal_photos_fill_coach
  before insert on public.meal_photos
  for each row execute function public.fill_coach_from_subscription();

drop trigger if exists workout_clips_fill_coach on public.workout_clips;
create trigger workout_clips_fill_coach
  before insert on public.workout_clips
  for each row execute function public.fill_coach_from_subscription();

-- ------------------------------------------------------------
-- realtime for the chat and the coach replies
-- (wrapped, because the publication may not exist on a fresh project)
-- ------------------------------------------------------------
do $$
begin
  alter publication supabase_realtime add table public.chat_messages;
exception when others then
  raise notice 'chat_messages not added to supabase_realtime: %', sqlerrm;
end $$;

do $$
begin
  alter publication supabase_realtime add table public.coach_replies;
exception when others then
  raise notice 'coach_replies not added to supabase_realtime: %', sqlerrm;
end $$;

-- ------------------------------------------------------------
-- grants for the helper functions
-- ------------------------------------------------------------
grant execute on function public.my_role(), public.my_coach_id(),
  public.is_my_coach(uuid), public.is_my_client(uuid),
  public.can_view_profile(uuid), public.can_view_workout(uuid)
  to authenticated;

grant execute on function public.cancel_my_subscription() to authenticated;

-- ============================================================
-- 17-client-goal-profiles.sql
-- The questionnaire answers live in their own table, one row per
-- answer set, newest row current. No goal columns on profiles.
-- See supabase/17-client-goal-profiles.sql for the full file.
-- ============================================================

-- ============================================================
-- 03-rls.sql
-- Row level security for the milestone-1 tables.
-- ============================================================

-- ============================================================
-- 03-rls.sql
-- Run this THIRD, after 02-functions-triggers.sql.
-- Row Level Security: a client sees only his own data plus the
-- coach he subscribes to; a coach sees only his own clients.
-- Also sets the exact column privileges (so nobody can promote
-- himself to coach, or set a subscription to active by hand).
-- ============================================================

-- ------------------------------------------------------------
-- start from zero: no default privileges on the public tables
-- ------------------------------------------------------------
revoke all on all tables in schema public from anon, authenticated;

grant usage on schema public to anon, authenticated;

-- ------------------------------------------------------------
-- enable RLS everywhere
-- ------------------------------------------------------------
alter table public.profiles            enable row level security;
alter table public.coaches             enable row level security;
alter table public.plans               enable row level security;
alter table public.subscriptions       enable row level security;
alter table public.workouts            enable row level security;
alter table public.workout_exercises   enable row level security;
alter table public.workout_assignments enable row level security;
alter table public.workout_logs        enable row level security;
alter table public.meal_photos         enable row level security;
alter table public.workout_clips       enable row level security;
alter table public.coach_replies       enable row level security;
alter table public.chat_messages       enable row level security;
alter table public.payments            enable row level security;
alter table public.push_tokens         enable row level security;

-- ============================================================
-- profiles
-- ============================================================
grant select on public.profiles to authenticated;
grant insert on public.profiles to authenticated;
grant update (full_name, phone, avatar_url) on public.profiles to authenticated;

drop policy if exists profiles_select on public.profiles;
create policy profiles_select on public.profiles
  for select to authenticated
  using (public.can_view_profile(id));

drop policy if exists profiles_insert_self on public.profiles;
create policy profiles_insert_self on public.profiles
  for insert to authenticated
  with check (id = auth.uid());

drop policy if exists profiles_update_self on public.profiles;
create policy profiles_update_self on public.profiles
  for update to authenticated
  using (id = auth.uid())
  with check (id = auth.uid());

-- ============================================================
-- coaches: public marketplace, owner writes
-- ============================================================
grant select on public.coaches to anon, authenticated;
grant insert, update, delete on public.coaches to authenticated;

drop policy if exists coaches_select_listed on public.coaches;
create policy coaches_select_listed on public.coaches
  for select to anon, authenticated
  using (is_listed or id = auth.uid() or public.is_my_coach(id));

drop policy if exists coaches_insert_self on public.coaches;
create policy coaches_insert_self on public.coaches
  for insert to authenticated
  with check (id = auth.uid() and public.my_role() = 'coach');

drop policy if exists coaches_update_self on public.coaches;
create policy coaches_update_self on public.coaches
  for update to authenticated
  using (id = auth.uid())
  with check (id = auth.uid());

-- ============================================================
-- plans
-- ============================================================
grant select on public.plans to anon, authenticated;
grant insert, update, delete on public.plans to authenticated;

drop policy if exists plans_select_active on public.plans;
create policy plans_select_active on public.plans
  for select to anon, authenticated
  using (is_active or coach_id = auth.uid());

drop policy if exists plans_write_owner on public.plans;
create policy plans_write_owner on public.plans
  for all to authenticated
  using (coach_id = auth.uid())
  with check (coach_id = auth.uid());

-- ============================================================
-- subscriptions: client creates a pending row, only the webhook
-- (service role) can activate it. Cancel goes through the RPC.
-- ============================================================
grant select, insert on public.subscriptions to authenticated;

drop policy if exists subscriptions_select_party on public.subscriptions;
create policy subscriptions_select_party on public.subscriptions
  for select to authenticated
  using (client_id = auth.uid() or coach_id = auth.uid());

drop policy if exists subscriptions_insert_self_pending on public.subscriptions;
create policy subscriptions_insert_self_pending on public.subscriptions
  for insert to authenticated
  with check (
    client_id = auth.uid()
    and status = 'pending'
    and public.my_role() = 'client'
  );

-- ============================================================
-- workouts / exercises
-- ============================================================
grant select on public.workouts to authenticated;
grant insert, update, delete on public.workouts to authenticated;

drop policy if exists workouts_select on public.workouts;
create policy workouts_select on public.workouts
  for select to authenticated
  using (public.can_view_workout(id));

drop policy if exists workouts_write_owner on public.workouts;
create policy workouts_write_owner on public.workouts
  for all to authenticated
  using (coach_id = auth.uid())
  with check (coach_id = auth.uid());

grant select on public.workout_exercises to authenticated;
grant insert, update, delete on public.workout_exercises to authenticated;

drop policy if exists workout_exercises_select on public.workout_exercises;
create policy workout_exercises_select on public.workout_exercises
  for select to authenticated
  using (public.can_view_workout(workout_id));

drop policy if exists workout_exercises_write_owner on public.workout_exercises;
create policy workout_exercises_write_owner on public.workout_exercises
  for all to authenticated
  using (exists (select 1 from public.workouts w
                 where w.id = workout_id and w.coach_id = auth.uid()))
  with check (exists (select 1 from public.workouts w
                      where w.id = workout_id and w.coach_id = auth.uid()));

-- ============================================================
-- assignments
-- ============================================================
grant select, insert, update, delete on public.workout_assignments to authenticated;

drop policy if exists assignments_select_party on public.workout_assignments;
create policy assignments_select_party on public.workout_assignments
  for select to authenticated
  using (client_id = auth.uid() or coach_id = auth.uid());

drop policy if exists assignments_write_coach on public.workout_assignments;
create policy assignments_write_coach on public.workout_assignments
  for all to authenticated
  using (coach_id = auth.uid())
  with check (coach_id = auth.uid() and public.is_my_client(client_id));

drop policy if exists assignments_update_client on public.workout_assignments;
create policy assignments_update_client on public.workout_assignments
  for update to authenticated
  using (client_id = auth.uid())
  with check (client_id = auth.uid());

-- ============================================================
-- logs
-- ============================================================
grant select, insert, delete on public.workout_logs to authenticated;

drop policy if exists logs_select_party on public.workout_logs;
create policy logs_select_party on public.workout_logs
  for select to authenticated
  using (
    client_id = auth.uid()
    or exists (select 1 from public.workout_assignments a
               where a.id = assignment_id and a.coach_id = auth.uid())
  );

drop policy if exists logs_insert_self on public.workout_logs;
create policy logs_insert_self on public.workout_logs
  for insert to authenticated
  with check (
    client_id = auth.uid()
    and exists (select 1 from public.workout_assignments a
                where a.id = assignment_id and a.client_id = auth.uid())
  );

drop policy if exists logs_delete_self on public.workout_logs;
create policy logs_delete_self on public.workout_logs
  for delete to authenticated
  using (client_id = auth.uid());

-- ============================================================
-- meal photos / workout clips
-- ============================================================
grant select, insert, delete on public.meal_photos to authenticated;

drop policy if exists meals_select_party on public.meal_photos;
create policy meals_select_party on public.meal_photos
  for select to authenticated
  using (client_id = auth.uid() or coach_id = auth.uid());

drop policy if exists meals_insert_self on public.meal_photos;
create policy meals_insert_self on public.meal_photos
  for insert to authenticated
  with check (client_id = auth.uid());

drop policy if exists meals_delete_self on public.meal_photos;
create policy meals_delete_self on public.meal_photos
  for delete to authenticated
  using (client_id = auth.uid());

grant select, insert, delete on public.workout_clips to authenticated;

drop policy if exists clips_select_party on public.workout_clips;
create policy clips_select_party on public.workout_clips
  for select to authenticated
  using (client_id = auth.uid() or coach_id = auth.uid());

drop policy if exists clips_insert_self on public.workout_clips;
create policy clips_insert_self on public.workout_clips
  for insert to authenticated
  with check (client_id = auth.uid());

drop policy if exists clips_delete_self on public.workout_clips;
create policy clips_delete_self on public.workout_clips
  for delete to authenticated
  using (client_id = auth.uid());

-- ============================================================
-- coach replies
-- ============================================================
grant select, insert, delete on public.coach_replies to authenticated;

drop policy if exists replies_select_party on public.coach_replies;
create policy replies_select_party on public.coach_replies
  for select to authenticated
  using (client_id = auth.uid() or coach_id = auth.uid());

drop policy if exists replies_insert_coach on public.coach_replies;
create policy replies_insert_coach on public.coach_replies
  for insert to authenticated
  with check (
    coach_id = auth.uid()
    and public.is_my_client(client_id)
    and (
      exists (select 1 from public.meal_photos m
              where m.id = meal_photo_id and m.coach_id = auth.uid())
      or exists (select 1 from public.workout_clips c
                 where c.id = workout_clip_id and c.coach_id = auth.uid())
    )
  );

drop policy if exists replies_delete_author on public.coach_replies;
create policy replies_delete_author on public.coach_replies
  for delete to authenticated
  using (coach_id = auth.uid());

-- ============================================================
-- chat
-- ============================================================
grant select, insert on public.chat_messages to authenticated;
grant update (read_at) on public.chat_messages to authenticated;

drop policy if exists chat_select_party on public.chat_messages;
create policy chat_select_party on public.chat_messages
  for select to authenticated
  using (client_id = auth.uid() or coach_id = auth.uid());

drop policy if exists chat_insert_party on public.chat_messages;
create policy chat_insert_party on public.chat_messages
  for insert to authenticated
  with check (
    sender_id = auth.uid()
    and (client_id = auth.uid() or coach_id = auth.uid())
    and (
      (client_id = auth.uid() and public.is_my_coach(coach_id))
      or (coach_id = auth.uid() and public.is_my_client(client_id))
    )
  );

drop policy if exists chat_update_read on public.chat_messages;
create policy chat_update_read on public.chat_messages
  for update to authenticated
  using (client_id = auth.uid() or coach_id = auth.uid())
  with check (client_id = auth.uid() or coach_id = auth.uid());

-- ============================================================
-- payments: read only, through the subscription
-- ============================================================
grant select on public.payments to authenticated;

drop policy if exists payments_select_party on public.payments;
create policy payments_select_party on public.payments
  for select to authenticated
  using (exists (
    select 1 from public.subscriptions s
    where s.id = subscription_id
      and (s.client_id = auth.uid() or s.coach_id = auth.uid())
  ));

-- ============================================================
-- push tokens
-- ============================================================
grant select, insert, update, delete on public.push_tokens to authenticated;

drop policy if exists push_tokens_own on public.push_tokens;
create policy push_tokens_own on public.push_tokens
  for all to authenticated
  using (profile_id = auth.uid())
  with check (profile_id = auth.uid());

-- ============================================================
-- 04-storage.sql
-- Storage buckets and their policies.
-- ============================================================

-- ============================================================
-- 04-storage.sql
-- Run this FOURTH, after 03-rls.sql.
-- Three buckets + their policies.
-- Path convention (the first folder is always a user id, the
-- policies depend on it):
--   meals/{client_id}/{uuid}.jpg
--   clips/{client_id}/{uuid}.mp4
--   avatars/{profile_id}/{uuid}.jpg
-- ============================================================

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values
  ('meals',   'meals',   false, 8388608,  array['image/jpeg','image/png','image/webp']),
  ('clips',   'clips',   false, 104857600, array['video/mp4','video/quicktime']),
  ('avatars', 'avatars', true,  4194304,  array['image/jpeg','image/png','image/webp'])
on conflict (id) do update
  set public             = excluded.public,
      file_size_limit    = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

-- ------------------------------------------------------------
-- helper: pull the client id out of a storage path
-- ------------------------------------------------------------
create or replace function public.storage_owner(p_name text)
returns uuid
language sql stable
as $$
  select nullif((storage.foldername(p_name))[1], '')::uuid;
$$;

-- ============================================================
-- meals (private)
-- ============================================================
drop policy if exists meals_upload_own on storage.objects;
create policy meals_upload_own on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'meals'
    and public.storage_owner(name) = auth.uid()
  );

drop policy if exists meals_read_party on storage.objects;
create policy meals_read_party on storage.objects
  for select to authenticated
  using (
    bucket_id = 'meals'
    and (
      public.storage_owner(name) = auth.uid()
      or public.is_my_client(public.storage_owner(name))
    )
  );

drop policy if exists meals_delete_own on storage.objects;
create policy meals_delete_own on storage.objects
  for delete to authenticated
  using (bucket_id = 'meals' and public.storage_owner(name) = auth.uid());

-- ============================================================
-- clips (private)
-- ============================================================
drop policy if exists clips_upload_own on storage.objects;
create policy clips_upload_own on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'clips'
    and public.storage_owner(name) = auth.uid()
  );

drop policy if exists clips_read_party on storage.objects;
create policy clips_read_party on storage.objects
  for select to authenticated
  using (
    bucket_id = 'clips'
    and (
      public.storage_owner(name) = auth.uid()
      or public.is_my_client(public.storage_owner(name))
    )
  );

drop policy if exists clips_delete_own on storage.objects;
create policy clips_delete_own on storage.objects
  for delete to authenticated
  using (bucket_id = 'clips' and public.storage_owner(name) = auth.uid());

-- ============================================================
-- avatars (public read, owner writes)
-- ============================================================
drop policy if exists avatars_upload_own on storage.objects;
create policy avatars_upload_own on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'avatars'
    and public.storage_owner(name) = auth.uid()
  );

drop policy if exists avatars_update_own on storage.objects;
create policy avatars_update_own on storage.objects
  for update to authenticated
  using (bucket_id = 'avatars' and public.storage_owner(name) = auth.uid())
  with check (bucket_id = 'avatars' and public.storage_owner(name) = auth.uid());

drop policy if exists avatars_read_all on storage.objects;
create policy avatars_read_all on storage.objects
  for select to anon, authenticated
  using (bucket_id = 'avatars');

-- ============================================================
-- NOTE on private buckets
-- 'meals' and 'clips' are private: the app must show them with a
-- signed URL (createSignedUrl, ~1 hour) and not with getPublicUrl.
-- ============================================================

-- ============================================================
-- 05-seed.sql
-- Demo coaches, plans, workouts and one assignment. Idempotent by id.
-- ============================================================

-- ============================================================
-- 05-seed.sql
-- Run this LAST (after 01..04).
-- Demo data so the app is not empty: three coaches with plans,
-- a few workouts with exercises, one demo client who is already
-- subscribed to coach 1, one assignment for today, a chat thread.
--
-- IMPORTANT: this creates real auth users. Their password is generated here
-- and thrown away, so no working credential lives in this file. The accounts
-- are coach1@demo.local, coach2@demo.local, coach3@demo.local and
-- client@demo.local; if you need to sign in as one of them, set a password for
-- it in the Supabase dashboard (Authentication -> Users), and delete all four
-- before anything goes live.
-- ============================================================

-- ------------------------------------------------------------
-- auth users (the trigger from 02 builds profiles + coaches)
-- ------------------------------------------------------------
insert into auth.users (
  instance_id, id, aud, role, email, encrypted_password,
  email_confirmed_at, created_at, updated_at,
  raw_app_meta_data, raw_user_meta_data,
  confirmation_token, recovery_token, email_change, email_change_token_new
)
values
  ('00000000-0000-0000-0000-000000000000','11111111-1111-1111-1111-111111111101','authenticated','authenticated',
   'coach1@demo.local', crypt(encode(gen_random_bytes(24), 'base64'), gen_salt('bf')), now(), now(), now(),
   '{"provider":"email","providers":["email"]}'::jsonb,
   '{"role":"coach","full_name":"Ahmed Khaled"}'::jsonb, '','','',''),
  ('00000000-0000-0000-0000-000000000000','11111111-1111-1111-1111-111111111102','authenticated','authenticated',
   'coach2@demo.local', crypt(encode(gen_random_bytes(24), 'base64'), gen_salt('bf')), now(), now(), now(),
   '{"provider":"email","providers":["email"]}'::jsonb,
   '{"role":"coach","full_name":"Omar Hassan"}'::jsonb, '','','',''),
  ('00000000-0000-0000-0000-000000000000','11111111-1111-1111-1111-111111111103','authenticated','authenticated',
   'coach3@demo.local', crypt(encode(gen_random_bytes(24), 'base64'), gen_salt('bf')), now(), now(), now(),
   '{"provider":"email","providers":["email"]}'::jsonb,
   '{"role":"coach","full_name":"Sara Nabil"}'::jsonb, '','','',''),
  ('00000000-0000-0000-0000-000000000000','22222222-2222-2222-2222-222222222201','authenticated','authenticated',
   'client@demo.local', crypt(encode(gen_random_bytes(24), 'base64'), gen_salt('bf')), now(), now(), now(),
   '{"provider":"email","providers":["email"]}'::jsonb,
   '{"role":"client","full_name":"Mahmoud"}'::jsonb, '','','','')
on conflict (id) do nothing;

-- ------------------------------------------------------------
-- coach details
-- ------------------------------------------------------------
update public.coaches set
  headline = 'Strength and hypertrophy coach',
  bio = 'Ten years coaching lifters from their first squat to their first meet.',
  specialty = 'Strength', city = 'Cairo', years_experience = 10,
  rating = 4.9, reviews_count = 128
where id = '11111111-1111-1111-1111-111111111101';

update public.coaches set
  headline = 'Fat loss and conditioning',
  bio = 'Plans built around your kitchen, not around a diet you will quit in two weeks.',
  specialty = 'Fat loss', city = 'Alexandria', years_experience = 7,
  rating = 4.8, reviews_count = 91
where id = '11111111-1111-1111-1111-111111111102';

update public.coaches set
  headline = 'Mobility, HIIT and postpartum',
  bio = 'Move better first, then get strong. Sessions you can do at home.',
  specialty = 'Mobility', city = 'Giza', years_experience = 6,
  rating = 5.0, reviews_count = 64
where id = '11111111-1111-1111-1111-111111111103';

-- ------------------------------------------------------------
-- plans
-- ------------------------------------------------------------
insert into public.plans (coach_id, name, description, price_cents, currency, interval_months, sessions_per_month, features, sort_order)
values
  ('11111111-1111-1111-1111-111111111101','Basic','Plan plus chat',80000,'EGP',1,8,
   array['Personal workout plan','Chat with your coach','Weekly check-in'],1),
  ('11111111-1111-1111-1111-111111111101','Pro','Plan, chat and form checks',150000,'EGP',1,12,
   array['Everything in Basic','Video form checks','Meal photo review','2 live sessions a month'],2),
  ('11111111-1111-1111-1111-111111111101','Elite','Full coaching',250000,'EGP',1,20,
   array['Everything in Pro','Weekly live session','Same-day replies','Monthly body composition review'],3),
  ('11111111-1111-1111-1111-111111111102','Starter','Get moving',60000,'EGP',1,6,
   array['3 workouts a week','Chat support'],1),
  ('11111111-1111-1111-1111-111111111102','Transform','12 week cut',120000,'EGP',1,10,
   array['5 workouts a week','Meal plan','Meal photo review'],2),
  ('11111111-1111-1111-1111-111111111103','Home','No equipment',70000,'EGP',1,8,
   array['Home workouts','Mobility routine'],1),
  ('11111111-1111-1111-1111-111111111103','HIIT','Conditioning',130000,'EGP',1,12,
   array['4 HIIT sessions a week','Live class access'],2)
on conflict (coach_id, name) do nothing;

-- ------------------------------------------------------------
-- workouts + exercises
-- ------------------------------------------------------------
insert into public.workouts (id, coach_id, title, description, level, duration_minutes)
values
  ('33333333-3333-3333-3333-333333333301','11111111-1111-1111-1111-111111111101','Push Day','Chest, shoulders, triceps. Leave one rep in the tank.','intermediate',65),
  ('33333333-3333-3333-3333-333333333302','11111111-1111-1111-1111-111111111101','Pull Day','Back and biceps, strict form over weight.','intermediate',60),
  ('33333333-3333-3333-3333-333333333303','11111111-1111-1111-1111-111111111102','Full Body Burn','Three rounds, short rests, keep moving.','beginner',45)
on conflict (id) do nothing;

insert into public.workout_exercises (workout_id, name, sets, reps, rest_seconds, target_muscle, position_index)
values
  ('33333333-3333-3333-3333-333333333301','Bench Press',4,'6-8',120,'Chest',1),
  ('33333333-3333-3333-3333-333333333301','Incline Dumbbell Press',3,'10',90,'Upper chest',2),
  ('33333333-3333-3333-3333-333333333301','Overhead Press',3,'8',90,'Shoulders',3),
  ('33333333-3333-3333-3333-333333333301','Cable Fly',3,'12-15',60,'Chest',4),
  ('33333333-3333-3333-3333-333333333301','Triceps Rope Pushdown',3,'12',60,'Triceps',5),
  ('33333333-3333-3333-3333-333333333301','Lateral Raise',3,'15',45,'Side delts',6),
  ('33333333-3333-3333-3333-333333333302','Deadlift',4,'5',180,'Back',1),
  ('33333333-3333-3333-3333-333333333302','Pull Up',4,'6-10',120,'Lats',2),
  ('33333333-3333-3333-3333-333333333302','Barbell Row',3,'8',90,'Mid back',3),
  ('33333333-3333-3333-3333-333333333302','Face Pull',3,'15',45,'Rear delts',4),
  ('33333333-3333-3333-3333-333333333302','Hammer Curl',3,'12',60,'Biceps',5),
  ('33333333-3333-3333-3333-333333333303','Goblet Squat',3,'15',45,'Quads',1),
  ('33333333-3333-3333-3333-333333333303','Push Up',3,'12-15',45,'Chest',2),
  ('33333333-3333-3333-3333-333333333303','Dumbbell Row',3,'12',45,'Back',3),
  ('33333333-3333-3333-3333-333333333303','Plank',3,'45s',30,'Core',4)
on conflict do nothing;

-- ------------------------------------------------------------
-- demo subscription (active, so the client home has content)
-- ------------------------------------------------------------
insert into public.subscriptions (id, client_id, coach_id, plan_id, status)
select '44444444-4444-4444-4444-444444444401',
       '22222222-2222-2222-2222-222222222201',
       '11111111-1111-1111-1111-111111111101',
       p.id,
       'active'
from public.plans p
where p.coach_id = '11111111-1111-1111-1111-111111111101' and p.name = 'Pro'
on conflict (id) do nothing;

-- ------------------------------------------------------------
-- today's workout for the demo client
-- ------------------------------------------------------------
insert into public.workout_assignments (id, workout_id, client_id, coach_id, scheduled_for, status)
values ('55555555-5555-5555-5555-555555555501','33333333-3333-3333-3333-333333333301',
        '22222222-2222-2222-2222-222222222201','11111111-1111-1111-1111-111111111101',
        current_date,'scheduled')
on conflict (id) do nothing;

-- ------------------------------------------------------------
-- a short chat thread
-- ------------------------------------------------------------
insert into public.chat_messages (client_id, coach_id, sender_id, body, created_at)
values
  ('22222222-2222-2222-2222-222222222201','11111111-1111-1111-1111-111111111101',
   '11111111-1111-1111-1111-111111111101','Plan for the week is in. Push today, pull tomorrow.', now() - interval '3 hours'),
  ('22222222-2222-2222-2222-222222222201','11111111-1111-1111-1111-111111111101',
   '22222222-2222-2222-2222-222222222201','On it. Bench felt heavy last time, should I drop the weight?', now() - interval '2 hours'),
  ('22222222-2222-2222-2222-222222222201','11111111-1111-1111-1111-111111111101',
   '11111111-1111-1111-1111-111111111101','Drop 5kg and keep the reps clean. Send me a clip of the last set.', now() - interval '1 hour')
on conflict do nothing;

-- ------------------------------------------------------------
-- the demo numbers above are the only fake rows. Everything else
-- (meal photos, clips) needs real files in Storage, so leave those
-- to the app.
-- ------------------------------------------------------------

-- ============================================================
-- 09-exercise-catalogue.sql
-- exercise_catalogue table and its read-only policy.
-- ============================================================

-- 09-exercise-catalogue.sql.txt
-- Exercise catalogue table + the shape a seed must have.
-- NOTHING IS IMPORTED YET. The client decides which licence we may use
-- (MIT subset / AGPL whole catalogue / our own). This file only creates the
-- table and the loader contract, so the seed can drop in unchanged.
--
-- Run after 01..08. Safe to re-run.

create table if not exists public.exercise_catalogue (
  -- Stable text id, never reused: the source's own id ("0025") or ours ("own-0001").
  id                text primary key,
  name              text not null,
  body_part         text not null,
  equipment         text not null,
  target_muscle     text not null,
  secondary_muscles text[] not null default '{}',
  category          text not null,
  difficulty        text,                     -- easy | medium | hard, nullable: sources rarely agree
  description       text,                     -- ours unless a licence covers the source's text
  instructions      text[] not null default '{}',
  media_path        text,                     -- Supabase storage path to a coach-uploaded clip or still
  is_hold           boolean not null default false,
  is_assisted       boolean not null default false,
  track_by          text,                     -- null | 'distance'
  needs_kit         text[] not null default '{}',
  -- Provenance, per row. Required by the licence audit.
  source            text not null,            -- 'opengym' | 'exercisedb' | 'own'
  source_license    text not null,            -- 'MIT' | 'AGPL-3.0' | 'proprietary'
  source_attribution text,                    -- the exact copyright line to show in credits
  created_at        timestamptz not null default now()
);

create index if not exists exercise_catalogue_body_part_idx on public.exercise_catalogue (body_part);
create index if not exists exercise_catalogue_equipment_idx on public.exercise_catalogue (equipment);

alter table public.exercise_catalogue enable row level security;

-- The catalogue is reference data: every signed-in user reads it, nobody writes it
-- from the app. Coaches' own exercises live in a separate table so this stays clean.
drop policy if exists "exercise catalogue readable by signed in users" on public.exercise_catalogue;
create policy "exercise catalogue readable by signed in users"
  on public.exercise_catalogue for select
  to authenticated
  using (true);

-- Loader contract (generated by scripts/build-exercise-seed.mjs once the licence is settled):
--   insert into public.exercise_catalogue
--     (id, name, body_part, equipment, target_muscle, secondary_muscles, category,
--      description, instructions, is_hold, is_assisted, track_by, needs_kit,
--      source, source_license, source_attribution)
--   values (...)
--   on conflict (id) do update set
--     name = excluded.name,
--     body_part = excluded.body_part,
--     equipment = excluded.equipment,
--     target_muscle = excluded.target_muscle,
--     secondary_muscles = excluded.secondary_muscles,
--     category = excluded.category,
--     description = excluded.description,
--     instructions = excluded.instructions,
--     source = excluded.source,
--     source_license = excluded.source_license,
--     source_attribution = excluded.source_attribution;

-- Expected seed size, measured from the openGym catalogue on 13 Dec 2026:
--   5,632 real exercises (6,554 files, 922 are variant stubs)
--   1,322 of them MIT lineage (names, muscles, instructions), 4,310 AGPL
--   every description and every translation is AGPL
--   media: proprietary, not importable under any option

-- ============================================================
-- 11-coach-authoring.sql
-- Coach authoring: catalogue links, training_programs, program_days, assignment send, per-exercise client status.
-- ============================================================

-- 11-coach-authoring.sql.txt
-- The coach authors everything. This adds what 01-schema.sql.txt was missing for
-- that model: catalogue links, a weekly program, and a per-exercise log line.
-- Run after 09/10. Safe to re-run.

-- ------------------------------------------------------------
-- workout_exercises: point at the catalogue row instead of free text only.
-- name stays as a snapshot so a renamed catalogue entry never rewrites history.
-- ------------------------------------------------------------
alter table public.workout_exercises
  add column if not exists catalogue_id text references public.exercise_catalogue (id) on delete set null,
  add column if not exists media_url    text,   -- coach upload in Storage; null = app shows the placeholder
  add column if not exists tempo        text,
  add column if not exists superset_group int;

create index if not exists workout_exercises_catalogue_idx
  on public.workout_exercises (catalogue_id);

-- ------------------------------------------------------------
-- training_programs: the weekly plan a coach builds and assigns.
-- (public.plans is the paid membership product; this is the training itself.)
-- ------------------------------------------------------------
create table if not exists public.training_programs (
  id          uuid primary key default gen_random_uuid(),
  coach_id    uuid not null references public.coaches (id) on delete cascade,
  title       text not null,
  goal        text,                        -- copied from the client's questionnaire when assigned
  weeks       int  not null default 4 check (weeks between 1 and 52),
  notes       text,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now(),
  unique (coach_id, title)
);

create table if not exists public.program_days (
  id          uuid primary key default gen_random_uuid(),
  program_id  uuid not null references public.training_programs (id) on delete cascade,
  week_index  int  not null default 1 check (week_index > 0),
  day_of_week int  not null check (day_of_week between 1 and 7),   -- 1 = Monday
  workout_id  uuid references public.workouts (id) on delete set null,  -- null = rest day
  label       text,                                                -- "Push", "Rest", "Cardio"
  created_at  timestamptz not null default now(),
  unique (program_id, week_index, day_of_week)
);

create index if not exists program_days_program_idx
  on public.program_days (program_id, week_index, day_of_week);

-- ------------------------------------------------------------
-- assigning a program to a client: start date + the coach's send.
-- ------------------------------------------------------------
alter table public.workout_assignments
  add column if not exists program_id uuid references public.training_programs (id) on delete set null,
  add column if not exists sent_at    timestamptz,
  add column if not exists seen_at    timestamptz;

create index if not exists assignments_program_idx
  on public.workout_assignments (program_id);

-- ------------------------------------------------------------
-- client logs: per exercise, done or skipped, with what he actually lifted.
-- ------------------------------------------------------------
alter table public.workout_logs
  add column if not exists skipped boolean not null default false,
  add column if not exists note    text;

create table if not exists public.workout_exercise_status (
  id            uuid primary key default gen_random_uuid(),
  assignment_id uuid not null references public.workout_assignments (id) on delete cascade,
  workout_exercise_id uuid not null references public.workout_exercises (id) on delete cascade,
  client_id     uuid not null references public.profiles (id) on delete cascade,
  status        text not null default 'pending'
                  check (status in ('pending','done','skipped')),
  updated_at    timestamptz not null default now(),
  unique (assignment_id, workout_exercise_id)
);

-- ------------------------------------------------------------
-- RLS: the coach writes, the client reads what was assigned to him.
-- The catalogue stays read-only for both (see 09).
-- ------------------------------------------------------------
alter table public.training_programs enable row level security;
alter table public.program_days      enable row level security;
alter table public.workout_exercise_status enable row level security;

drop policy if exists "coach owns his programs" on public.training_programs;
create policy "coach owns his programs" on public.training_programs
  for all to authenticated
  using (coach_id = auth.uid())
  with check (coach_id = auth.uid());

drop policy if exists "program days follow the program" on public.program_days;
create policy "program days follow the program" on public.program_days
  for all to authenticated
  using (exists (select 1 from public.training_programs p
                 where p.id = program_id and p.coach_id = auth.uid()))
  with check (exists (select 1 from public.training_programs p
                 where p.id = program_id and p.coach_id = auth.uid()));

drop policy if exists "client reads own exercise status" on public.workout_exercise_status;
create policy "client reads own exercise status" on public.workout_exercise_status
  for select to authenticated
  using (client_id = auth.uid());

drop policy if exists "client writes own exercise status" on public.workout_exercise_status;
create policy "client writes own exercise status" on public.workout_exercise_status
  for insert to authenticated
  with check (client_id = auth.uid());

drop policy if exists "client updates own exercise status" on public.workout_exercise_status;
create policy "client updates own exercise status" on public.workout_exercise_status
  for update to authenticated
  using (client_id = auth.uid())
  with check (client_id = auth.uid());

-- The client never writes workouts, program days or assignments: those policies
-- live in 03-rls.sql and stay coach-only. Verify there before wiring the UI.

-- ============================================================
-- Explicit grants for the tables created after the blanket revoke in 03-rls.sql
-- ============================================================
-- 03-rls.sql runs `revoke all on all tables in schema public from anon, authenticated`
-- and then grants each table by hand. Four tables are created later in this file, so
-- that revoke never touched them and they would have depended on the project's
-- default privileges. Spelled out here so a fresh project and a re-run behave the same.
grant select on public.exercise_catalogue to authenticated;
grant select, insert, update, delete on public.training_programs       to authenticated;
grant select, insert, update, delete on public.program_days           to authenticated;
grant select, insert, update         on public.workout_exercise_status to authenticated;

-- ============================================================
-- A client reads the program he was assigned
-- ============================================================
-- Program authoring is coach-only, but the client's plan screen has to show the
-- week he was given. He reads a program only when one of its days points at a
-- workout assigned to him.
--
-- This goes through a SECURITY DEFINER function on purpose: a policy on
-- training_programs that selects from program_days would re-enter the policy on
-- program_days, which selects from training_programs, and Postgres answers with
-- "infinite recursion detected in policy". A definer function reads the tables
-- without applying their policies, so the loop never starts.
create or replace function public.client_has_program(p_program uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
      from public.program_days d
      join public.workout_assignments a on a.workout_id = d.workout_id
     where d.program_id = p_program
       and a.client_id = auth.uid()
  );
$$;

grant execute on function public.client_has_program(uuid) to authenticated;

drop policy if exists "client reads own program" on public.training_programs;
create policy "client reads own program" on public.training_programs
  for select to authenticated
  using (public.client_has_program(id));

drop policy if exists "client reads days of own program" on public.program_days;
create policy "client reads days of own program" on public.program_days
  for select to authenticated
  using (public.client_has_program(program_id));
