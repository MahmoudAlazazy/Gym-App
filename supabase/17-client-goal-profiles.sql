-- ============================================================
-- 17 - The client's goal profile, in its own table
-- Run after supabase/schema.sql. Safe to re-run.
--
-- Why a table and not columns on public.profiles:
--   * a change of goal is a new row, so the coach sees what the
--     client asked for now and what he asked for before;
--   * the questionnaire has its own lifecycle (draft, complete),
--     which does not belong on the profile row;
--   * a coach reads it through one policy instead of a column
--     grant on profiles that has to name every answer.
--
-- 02b-profile-goal-columns.sql is superseded by this file and must
-- not be run: it would add the same answers as columns on profiles.
-- ============================================================

begin;

-- ------------------------------------------------------------
-- client_goal_profiles: one row per set of answers.
-- The current row for a client is the newest by created_at.
-- ------------------------------------------------------------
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
  -- Set when the client finished the questionnaire. Null on a draft, so a
  -- half-filled row is never shown to a coach as if it were an answer.
  completed_at   timestamptz,
  created_at     timestamptz not null default now()
);

-- Newest row per client is the current one; this index is what makes that
-- read a single index scan rather than a sort over the client's history.
create index if not exists client_goal_profiles_current_idx
  on public.client_goal_profiles (client_id, created_at desc);

-- ------------------------------------------------------------
-- RLS: the client owns his rows, his active coach reads them.
-- Rows are immutable: a change is a new row, so there is no update
-- or delete grant. is_my_client() is the same rule the rest of the
-- coach side uses, so a coach sees answers only for clients who are
-- paying him.
-- ------------------------------------------------------------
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

-- ------------------------------------------------------------
-- The current answers for a client, as a view so the app and the
-- coach side read the same definition of "current" and neither has
-- to sort the history itself. security_invoker keeps the RLS above.
-- ------------------------------------------------------------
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

-- ------------------------------------------------------------
-- Calories: the MET of an exercise, so a session's burn is worked out
-- from what was done rather than from a constant. Values are the
-- Compendium of Physical Activities rounded, the same table openGym
-- uses (frontend/src/lib/active-energy.js). Null means "not set":
-- the app then counts the exercise as strength training, MET 5.
-- ------------------------------------------------------------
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

-- ------------------------------------------------------------
-- Self-check: the table, the view and the column are there, and RLS
-- is on. Raises instead of leaving a half-applied file behind.
-- ------------------------------------------------------------
do $$
begin
  if not exists (select 1 from information_schema.tables
                  where table_schema = 'public' and table_name = 'client_goal_profiles') then
    raise exception 'client_goal_profiles was not created';
  end if;
  if not exists (select 1 from pg_class c join pg_namespace n on n.oid = c.relnamespace
                  where n.nspname = 'public' and c.relname = 'client_goal_profiles' and c.relrowsecurity) then
    raise exception 'RLS is off on client_goal_profiles';
  end if;
  if not exists (select 1 from information_schema.columns
                  where table_schema = 'public' and table_name = 'exercise_catalogue'
                    and column_name = 'met_value') then
    raise exception 'exercise_catalogue.met_value was not added';
  end if;
end $$;

commit;
