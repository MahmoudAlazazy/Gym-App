-- ============================================================================
-- 18 - Everything the app needs that the live project does not have yet
--
-- Run this once in the Supabase SQL editor, as the project owner. It is
-- idempotent: running it a second time changes nothing and raises nothing.
-- Nothing here drops a table or a column, and nothing deletes a row.
--
-- What it adds, and why the app needs each one:
--   1. coaches.display_name (plus specialities, verification_path, applied_at,
--      which the approval function writes) - without display_name the coach
--      cards and the plan header have no name to show.
--   2. approve_coach_application(), recreated so approval lands the applicant's
--      full name on the directory row.
--   3. workout_assignments.program_id / sent_at and
--      workout_exercises.catalogue_id / media_url - the plan screen reads the
--      program through the assignment, and the calorie estimate reads the
--      catalogue link. Without them those screens fail with 42703.
--   4. client_goal_profiles: the questionnaire answers, one row per answer set,
--      newest row current, with its RLS and the current_goal_profile view.
--   5. exercise_catalogue.met_value, backfilled by category - the MET behind
--      the calorie estimate.
--
-- NOT in this file on purpose: the profile goal columns from the old 02b file.
-- They are superseded by client_goal_profiles and must not be created.
-- ============================================================================

begin;

-- ----------------------------------------------------------------------------
-- 0. Preconditions. Refuse rather than build on a project that is not ready.
-- ----------------------------------------------------------------------------
do $$
declare
  v_missing text;
  v_no_rls  text;
begin
  select string_agg(t, ', ') into v_missing
    from unnest(array['profiles','coaches','exercise_catalogue',
                      'workout_assignments','workout_exercises',
                      'training_programs','program_days','subscriptions',
                      'coach_applications']) t
   where not exists (select 1 from information_schema.tables
                      where table_schema = 'public' and table_name = t);
  if v_missing is not null then
    raise exception 'STOP: these tables are missing: %. Run schema.sql and 16-coach-applications.sql first.', v_missing;
  end if;

  select string_agg(c.relname, ', ') into v_no_rls
    from pg_class c
    join pg_namespace n on n.oid = c.relnamespace
   where n.nspname = 'public'
     and c.relname in ('profiles','coaches','workout_assignments','workout_exercises')
     and not c.relrowsecurity;
  if v_no_rls is not null then
    raise exception 'STOP: row level security is off on %. This file will not add a table next to an unprotected one.', v_no_rls;
  end if;
end $$;

-- ----------------------------------------------------------------------------
-- 1. The coach directory columns the app reads and the approval writes.
-- ----------------------------------------------------------------------------
alter table public.coaches
  add column if not exists display_name      text,
  add column if not exists specialities      text[] not null default '{}',
  add column if not exists verification_path text,
  add column if not exists applied_at        timestamptz;

create index if not exists coaches_listed_idx on public.coaches (is_listed) where is_listed;

-- ----------------------------------------------------------------------------
-- 2. Approval: the one place a client becomes a coach. Recreated so the
--    applicant's full name lands on the directory row.
-- ----------------------------------------------------------------------------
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
  v_user   uuid;
  v_status text;
  v_app    public.coach_applications;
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

  perform set_config('app.coach_approval', 'on', true);

  if p_approve then
    if v_app.full_name is null or v_app.bio is null or v_app.verification_path is null then
      raise exception 'application % is incomplete (name, bio and verification document are required)', p_application;
    end if;

    update public.coach_applications
       set status = 'approved', reviewed_at = now(), reviewed_by = auth.uid(),
           review_note = p_note
     where id = p_application;

    update public.profiles
       set role      = 'coach',
           full_name = coalesce(full_name, v_app.full_name),
           phone     = coalesce(phone, v_app.phone)
     where id = v_user;

    insert into public.coaches
      (id, display_name, headline, bio, specialty, years_experience, specialities,
       verification_path, applied_at, is_listed)
    values
      (v_user, v_app.full_name, null, v_app.bio, v_app.specialities[1],
       v_app.years_experience, v_app.specialities, v_app.verification_path,
       v_app.submitted_at, false)
    on conflict (id) do update
      set display_name      = excluded.display_name,
          bio               = excluded.bio,
          specialty         = excluded.specialty,
          years_experience  = excluded.years_experience,
          specialities      = excluded.specialities,
          verification_path = excluded.verification_path,
          applied_at        = excluded.applied_at;

    perform set_config('app.coach_approval', 'off', true);
    return 'approved';
  end if;

  update public.coach_applications
     set status = 'rejected', reviewed_at = now(), reviewed_by = auth.uid(),
         review_note = p_note
   where id = p_application;

  perform set_config('app.coach_approval', 'off', true);
  return 'rejected';
end $$;

revoke all on function public.approve_coach_application(uuid, boolean, text) from public;
revoke all on function public.approve_coach_application(uuid, boolean, text) from anon;
revoke all on function public.approve_coach_application(uuid, boolean, text) from authenticated;

-- ----------------------------------------------------------------------------
-- 3. The columns the plan screen and the calorie estimate read.
-- ----------------------------------------------------------------------------
alter table public.workout_assignments
  add column if not exists program_id uuid references public.training_programs (id) on delete set null,
  add column if not exists sent_at    timestamptz;

create index if not exists assignments_program_idx on public.workout_assignments (program_id);

alter table public.workout_exercises
  add column if not exists catalogue_id text references public.exercise_catalogue (id) on delete set null,
  add column if not exists media_url    text;

create index if not exists workout_exercises_catalogue_idx on public.workout_exercises (catalogue_id);

-- ----------------------------------------------------------------------------
-- 4. The questionnaire answers, in their own table.
-- ----------------------------------------------------------------------------
create table if not exists public.client_goal_profiles (
  id             uuid primary key default gen_random_uuid(),
  client_id      uuid not null references public.profiles (id) on delete cascade,
  goal           text not null
                   check (goal in ('lose_weight','build_muscle','get_in_shape','general_fitness')),
  weight_kg      numeric(5,1) check (weight_kg is null or weight_kg between 30 and 350),
  height_cm      numeric(5,1) check (height_cm is null or height_cm between 100 and 250),
  age            int          check (age is null or age between 12 and 100),
  experience     text         check (experience is null or experience in ('beginner','intermediate','advanced')),
  days_per_week  int          check (days_per_week is null or days_per_week between 1 and 7),
  environment    text         check (environment is null or environment in ('gym','home')),
  injuries       text,
  preferred_time text,
  completed_at   timestamptz,
  created_at     timestamptz not null default now()
);

create index if not exists client_goal_profiles_current_idx
  on public.client_goal_profiles (client_id, created_at desc);

alter table public.client_goal_profiles enable row level security;

revoke all on public.client_goal_profiles from anon, authenticated;
grant select, insert on public.client_goal_profiles to authenticated;

drop policy if exists client_goal_profiles_select on public.client_goal_profiles;
create policy client_goal_profiles_select on public.client_goal_profiles
  for select to authenticated
  using (client_id = auth.uid() or public.is_my_client(client_id));

drop policy if exists client_goal_profiles_insert_self on public.client_goal_profiles;
create policy client_goal_profiles_insert_self on public.client_goal_profiles
  for insert to authenticated
  with check (client_id = auth.uid());

create or replace view public.current_goal_profile
with (security_invoker = true) as
select distinct on (g.client_id)
       g.client_id,
       g.id,
       g.goal,
       g.weight_kg,
       g.height_cm,
       g.age,
       g.experience,
       g.days_per_week,
       g.environment,
       g.injuries,
       g.preferred_time,
       g.completed_at,
       g.created_at
  from public.client_goal_profiles g
 order by g.client_id, g.created_at desc, g.id desc;

grant select on public.current_goal_profile to authenticated;

-- ----------------------------------------------------------------------------
-- 5. MET per exercise, so a session's burn is worked out from what was done.
--    Values are the Compendium of Physical Activities rounded, the same table
--    openGym uses. Only fills rows that have no value yet.
-- ----------------------------------------------------------------------------
alter table public.exercise_catalogue
  add column if not exists met_value numeric(4,1)
    check (met_value is null or met_value between 1 and 20);

update public.exercise_catalogue
   set met_value = case category
                     when 'strength'    then 5.0
                     when 'olympic'     then 6.0
                     when 'plyometrics' then 8.0
                     when 'cardio'      then 6.0
                     when 'stretching'  then 2.3
                   end
 where met_value is null
   and category in ('strength','olympic','plyometrics','cardio','stretching');

-- ----------------------------------------------------------------------------
-- 6. Self-check: everything this file promised is actually there.
-- ----------------------------------------------------------------------------
do $$
declare
  v_missing text;
begin
  select string_agg(x, ', ') into v_missing
    from (
      select 'coaches.display_name' as x
       where not exists (select 1 from information_schema.columns
                          where table_schema='public' and table_name='coaches' and column_name='display_name')
      union all
      select 'workout_assignments.program_id'
       where not exists (select 1 from information_schema.columns
                          where table_schema='public' and table_name='workout_assignments' and column_name='program_id')
      union all
      select 'workout_assignments.sent_at'
       where not exists (select 1 from information_schema.columns
                          where table_schema='public' and table_name='workout_assignments' and column_name='sent_at')
      union all
      select 'workout_exercises.catalogue_id'
       where not exists (select 1 from information_schema.columns
                          where table_schema='public' and table_name='workout_exercises' and column_name='catalogue_id')
      union all
      select 'exercise_catalogue.met_value'
       where not exists (select 1 from information_schema.columns
                          where table_schema='public' and table_name='exercise_catalogue' and column_name='met_value')
      union all
      select 'client_goal_profiles'
       where not exists (select 1 from information_schema.tables
                          where table_schema='public' and table_name='client_goal_profiles')
      union all
      select 'current_goal_profile'
       where not exists (select 1 from information_schema.views
                          where table_schema='public' and table_name='current_goal_profile')
      union all
      select 'approve_coach_application'
       where not exists (select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace
                          where n.nspname='public' and p.proname='approve_coach_application')
    ) q;
  if v_missing is not null then
    raise exception 'STOP: this file did not finish: %', v_missing;
  end if;

  if not exists (select 1 from pg_class c join pg_namespace n on n.oid = c.relnamespace
                  where n.nspname='public' and c.relname='client_goal_profiles' and c.relrowsecurity) then
    raise exception 'STOP: RLS is off on client_goal_profiles';
  end if;
end $$;

commit;
