-- ============================================================
-- 16 - Coach registration: schema, storage, RLS, approval
--
-- One file. Safe to run on his live project, which already has
-- schema.sql, 15-fix-signup-role.sql and the seed files applied.
-- Running it a second time changes nothing: every object is created
-- with "if not exists", replaced with "create or replace", or dropped
-- and recreated (policies, triggers).
--
-- What it covers: everything the three-step wizard actually writes.
--   step 1 personal      full_name, email, phone, date_of_birth, country
--   step 2 professional  specialities[], years_experience, certifications, bio
--   step 3 verification  verification_path (private storage object)
-- plus the review columns (status, submitted_at, reviewed_at, reviewed_by,
-- review_note), the coach-side columns an approval lands on, and one
-- defined approval operation.
--
-- The rule this file enforces: registering is not being a coach. The
-- account stays a client; the application is a row; the coach role and
-- the public directory row exist only after approve_coach_application().
--
-- Depends on schema.sql for two tables it will not create: public.profiles and
-- public.coaches. Their RLS and policies belong to schema.sql, and a profiles
-- table created without them is the sign-up hole we closed in
-- 15-fix-signup-role.sql, so this file checks that both exist with RLS on and
-- stops with a clear message if they do not. The two helper functions it uses
-- (touch_updated_at, storage_owner) are re-created here idempotently.
-- ============================================================

begin;

-- ------------------------------------------------------------
-- 0. dependencies this file needs, created if they are missing
-- ------------------------------------------------------------

-- the updated_at trigger body from schema.sql
create or replace function public.touch_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at := now();
  return new;
end $$;

-- storage.objects name -> owner uuid, first path segment (schema.sql)
create or replace function public.storage_owner(p_name text)
returns uuid
language sql stable
as $$
  select nullif((storage.foldername(p_name))[1], '')::uuid;
$$;

-- The two tables the approval path writes to are NOT created here.
--
-- They come from schema.sql, which owns their RLS and their policies. This file
-- will not create them, because a profiles table created without its policies
-- is exactly the sign-up hole we closed in 15-fix-signup-role.sql. If either is
-- missing, or RLS is off on either, this file stops instead of guessing.
do $$
begin
  if to_regclass('public.profiles') is null then
    raise exception 'public.profiles is missing: run schema.sql first';
  end if;
  if to_regclass('public.coaches') is null then
    raise exception 'public.coaches is missing: run schema.sql first';
  end if;
  if not (select relrowsecurity from pg_class where oid = 'public.profiles'::regclass) then
    raise exception 'public.profiles has RLS disabled: fix that before running this file';
  end if;
  if not (select relrowsecurity from pg_class where oid = 'public.coaches'::regclass) then
    raise exception 'public.coaches has RLS disabled: fix that before running this file';
  end if;
end $$;

-- ------------------------------------------------------------
-- 1. the application row
--
-- status is text with a check constraint rather than an enum type on
-- purpose: a later state (say 'withdrawn' or 'expired') is then a one-line
-- constraint change instead of ALTER TYPE, which cannot run inside a
-- transaction block like this one.
-- ------------------------------------------------------------
create table if not exists public.coach_applications (
  id                uuid primary key default gen_random_uuid(),
  user_id           uuid not null unique references public.profiles (id) on delete cascade,

  -- step 1
  full_name         text,
  email             text,
  phone             text,
  date_of_birth     date,
  country           text,

  -- step 2
  specialities      text[] not null default '{}',
  years_experience  int,
  certifications    text,
  bio               text,

  -- step 3: private storage path in the coach-docs bucket
  verification_path text,

  -- review
  status            text not null default 'draft',
  submitted_at      timestamptz,
  reviewed_at       timestamptz,
  reviewed_by       uuid references public.profiles (id) on delete set null,
  review_note       text,

  created_at        timestamptz not null default now(),
  updated_at        timestamptz not null default now()
);

-- Explicit alters for every wizard column, because "create table if not
-- exists" skips a table that already exists and would leave a column off.
alter table public.coach_applications add column if not exists full_name         text;
alter table public.coach_applications add column if not exists email             text;
alter table public.coach_applications add column if not exists phone             text;
alter table public.coach_applications add column if not exists date_of_birth     date;
alter table public.coach_applications add column if not exists country           text;
alter table public.coach_applications add column if not exists specialities      text[] not null default '{}';
alter table public.coach_applications add column if not exists years_experience  int;
alter table public.coach_applications add column if not exists certifications    text;
alter table public.coach_applications add column if not exists bio               text;
alter table public.coach_applications add column if not exists verification_path text;
alter table public.coach_applications add column if not exists status            text not null default 'draft';
alter table public.coach_applications add column if not exists submitted_at      timestamptz;
alter table public.coach_applications add column if not exists reviewed_at       timestamptz;
alter table public.coach_applications add column if not exists reviewed_by       uuid references public.profiles (id) on delete set null;
alter table public.coach_applications add column if not exists review_note       text;
alter table public.coach_applications add column if not exists created_at        timestamptz not null default now();
alter table public.coach_applications add column if not exists updated_at        timestamptz not null default now();

-- the state machine, as a constraint (dropped first so a re-run is clean)
alter table public.coach_applications drop constraint if exists coach_applications_status_check;
alter table public.coach_applications add  constraint coach_applications_status_check
  check (status in ('draft','pending','approved','rejected'));

alter table public.coach_applications drop constraint if exists coach_applications_years_experience_check;
alter table public.coach_applications add  constraint coach_applications_years_experience_check
  check (years_experience is null or (years_experience >= 0 and years_experience <= 60));

alter table public.coach_applications drop constraint if exists coach_applications_email_check;
alter table public.coach_applications add  constraint coach_applications_email_check
  check (email is null or email ~* '^[^@\s]+@[^@\s]+\.[^@\s]+$');

-- ------------------------------------------------------------
-- 2. indexes
-- ------------------------------------------------------------
-- one application per user, and the review queue in submission order
create unique index if not exists coach_applications_user_id_key
  on public.coach_applications (user_id);

create index if not exists coach_applications_status_idx
  on public.coach_applications (status, submitted_at desc nulls last);

-- "who can train powerlifting" and "who applied as a coach for <email>"
create index if not exists coach_applications_specialities_idx
  on public.coach_applications using gin (specialities);

create index if not exists coach_applications_email_idx
  on public.coach_applications (lower(email));

-- ------------------------------------------------------------
-- 3. updated_at + the transition guard
--
-- The guard is what makes "blocked once approved or rejected" a database
-- fact and not just a policy: an applicant cannot move his own row out of
-- pending into draft (to resubmit), cannot flip it to approved, and cannot
-- re-point user_id. approve_coach_application() lifts the guard for its own
-- transaction by setting app.coach_approval.
-- ------------------------------------------------------------
drop trigger if exists coach_applications_touch on public.coach_applications;
create trigger coach_applications_touch
  before update on public.coach_applications
  for each row execute function public.touch_updated_at();

create or replace function public.coach_applications_guard()
returns trigger
language plpgsql
as $$
begin
  -- user_id never moves
  if new.user_id is distinct from old.user_id then
    raise exception 'coach_applications.user_id is immutable';
  end if;

  -- the approval function is the only writer allowed past a decision
  if coalesce(current_setting('app.coach_approval', true), '') = 'on' then
    return new;
  end if;

  if old.status in ('approved','rejected') then
    raise exception 'application is already %, it cannot be edited', old.status;
  end if;

  -- an applicant may only ever ask for draft or pending
  if new.status not in ('draft','pending') then
    raise exception 'status % cannot be set from the app', new.status;
  end if;

  if old.status = 'pending' and new.status = 'draft' then
    raise exception 'a submitted application cannot be pulled back to draft';
  end if;

  return new;
end $$;

drop trigger if exists coach_applications_guard on public.coach_applications;
create trigger coach_applications_guard
  before update on public.coach_applications
  for each row execute function public.coach_applications_guard();

-- ------------------------------------------------------------
-- 4. RLS: an applicant reads and writes only his own row, and only
--    while it is draft or pending. No delete. Nobody else reads it.
-- ------------------------------------------------------------
alter table public.coach_applications enable row level security;
-- not "force row level security": the approval function runs as the table
-- owner, and forcing RLS on the owner is a needless way to break it.

revoke all on public.coach_applications from anon;
grant select, insert, update on public.coach_applications to authenticated;

drop policy if exists coach_applications_own on public.coach_applications;
create policy coach_applications_own on public.coach_applications
  for select to authenticated
  using (user_id = auth.uid());

drop policy if exists coach_applications_insert_own on public.coach_applications;
create policy coach_applications_insert_own on public.coach_applications
  for insert to authenticated
  with check (user_id = auth.uid() and status in ('draft','pending'));

drop policy if exists coach_applications_update_own on public.coach_applications;
create policy coach_applications_update_own on public.coach_applications
  for update to authenticated
  using (user_id = auth.uid() and status in ('draft','pending'))
  with check (user_id = auth.uid() and status in ('draft','pending'));

-- There is deliberately no select policy for other users and no delete
-- policy for anyone: reviewers read through the service role.

-- ------------------------------------------------------------
-- 5. the private bucket the verification document goes into
-- ------------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values
  ('coach-docs', 'coach-docs', false, 10485760,
   array['image/jpeg','image/png','image/webp','application/pdf'])
on conflict (id) do update
  set public             = excluded.public,
      file_size_limit    = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

-- Path convention: coach-docs/<user id>/<timestamp>.<ext>
drop policy if exists coach_docs_upload_own on storage.objects;
create policy coach_docs_upload_own on storage.objects
  for insert to authenticated
  with check (bucket_id = 'coach-docs' and public.storage_owner(name) = auth.uid());

drop policy if exists coach_docs_read_own on storage.objects;
create policy coach_docs_read_own on storage.objects
  for select to authenticated
  using (bucket_id = 'coach-docs' and public.storage_owner(name) = auth.uid());

-- a reviewer (service role) reads any object in the bucket; the app roles
-- cannot, so there is no policy for them beyond the two above.

-- ------------------------------------------------------------
-- 6. coach-side columns an approval has to land on
--
-- public.coaches is the directory card. It has a single "specialty" text,
-- so the application's first speciality goes there and the full list stays
-- on the application row. bio and years_experience carry across. is_listed
-- stays false until the coach fills the card in, so a half-built profile
-- never shows up in the marketplace.
-- ------------------------------------------------------------
alter table public.coaches add column if not exists display_name      text;
alter table public.coaches add column if not exists verification_path text;
alter table public.coaches add column if not exists specialities      text[] not null default '{}';
alter table public.coaches add column if not exists applied_at        timestamptz;

create index if not exists coaches_listed_idx on public.coaches (is_listed) where is_listed;

-- ------------------------------------------------------------
-- 7. approval: the one place a client becomes a coach
-- ------------------------------------------------------------
create or replace function public.approve_coach_application(
  p_application uuid,
  p_approve boolean,
  p_note text default null
)
returns text
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_user uuid;
  v_status text;
  v_app public.coach_applications;
begin
  select * into v_app from public.coach_applications where id = p_application;
  if not found then
    raise exception 'no application %', p_application;
  end if;

  v_user   := v_app.user_id;
  v_status := v_app.status;

  if v_status not in ('draft','pending') then
    raise exception 'application % is already %', p_application, v_status;
  end if;

  -- let the guard trigger see that this update is the approval, not the app
  perform set_config('app.coach_approval', 'on', true);

  if p_approve then
    if v_app.full_name is null or v_app.bio is null or v_app.verification_path is null then
      raise exception 'application % is incomplete (name, bio and verification document are required)', p_application;
    end if;

    update public.coach_applications
       set status = 'approved', reviewed_at = now(), reviewed_by = auth.uid(),
           review_note = p_note
     where id = p_application;

    -- the role flip
    update public.profiles
       set role = 'coach',
           full_name = coalesce(full_name, v_app.full_name),
           phone     = coalesce(phone, v_app.phone)
     where id = v_user;

    -- the directory card, created but not listed until it is filled in
    insert into public.coaches
      (id, display_name, headline, bio, specialty, years_experience, specialities,
       verification_path, applied_at, is_listed)
    values
      (v_user, v_app.full_name, null, v_app.bio, v_app.specialities[1],
       v_app.years_experience, v_app.specialities, v_app.verification_path,
       v_app.submitted_at, false)
    on conflict (id) do update
      set display_name     = excluded.display_name,
          bio              = excluded.bio,
          specialty        = excluded.specialty,
          years_experience = excluded.years_experience,
          specialities     = excluded.specialities,
          verification_path= excluded.verification_path,
          applied_at       = excluded.applied_at;

    perform set_config('app.coach_approval', 'off', true);
    return 'approved';
  else
    update public.coach_applications
       set status = 'rejected', reviewed_at = now(), reviewed_by = auth.uid(),
           review_note = p_note
     where id = p_application;

    perform set_config('app.coach_approval', 'off', true);
    return 'rejected';
  end if;
end $$;

-- Only the service role may decide an application. An app-facing role
-- cannot call this at all.
revoke all on function public.approve_coach_application(uuid, boolean, text) from public;
revoke all on function public.approve_coach_application(uuid, boolean, text) from anon;
revoke all on function public.approve_coach_application(uuid, boolean, text) from authenticated;

-- ------------------------------------------------------------
-- 8. self-check: the shape the app expects
-- ------------------------------------------------------------
do $$
declare
  v_missing text;
begin
  select string_agg(c, ', ') into v_missing
    from unnest(array['full_name','email','phone','date_of_birth','country',
                      'specialities','years_experience','certifications','bio',
                      'verification_path','status','submitted_at']) c
   where not exists (
     select 1 from information_schema.columns
      where table_schema = 'public'
        and table_name = 'coach_applications'
        and column_name = c);

  if v_missing is not null then
    raise exception 'coach_applications is missing: %', v_missing;
  end if;
end $$;

commit;

-- ============================================================
-- After running this:
--   * the wizard can insert and update its own row while draft/pending
--   * submitting sets status = 'pending' and submitted_at
--   * only the service role can call approve_coach_application(id, true/false, note)
--   * approving flips profiles.role to 'coach' and creates the coaches row
--     with is_listed = false; the coach fills the card in, then it lists
-- ============================================================
