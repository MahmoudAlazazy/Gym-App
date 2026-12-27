-- ============================================================
-- 32 - A coach may not act as a coach until an admin approves him
--
-- Every authoring policy keyed on ownership alone: coach_id = auth.uid(). Any
-- signed-in account could therefore create programs, workouts, exercises,
-- assignments, meal-library entries and plans under its own id, approved or not.
-- Approval lives in coach_applications.status, so the policies now key on that
-- column through is_approved_coach() rather than on the role or on ownership.
--
-- Selects are untouched: a pending applicant can still see the directory and
-- his own row, he just cannot write coach data. coaches_insert_self already
-- requires my_role() = 'coach', which approval is what sets.
--
-- Idempotent: the function is replaced and every policy is dropped and recreated.
-- ============================================================

create or replace function public.is_approved_coach(p_user uuid default auth.uid())
returns boolean
language sql
stable
security definer
set search_path to 'public', 'pg_temp'
as $$
  select exists (
    select 1
      from public.coach_applications a
     where a.user_id = p_user
       and a.status = 'approved'
  );
$$;

comment on function public.is_approved_coach(uuid) is
  'True when this user has an approved coach application. The gate every coach authoring policy keys on.';

grant execute on function public.is_approved_coach(uuid) to authenticated;

-- Programs and their days.
drop policy if exists "coach owns his programs" on public.training_programs;
create policy "coach owns his programs" on public.training_programs
  for all to authenticated
  using (coach_id = auth.uid() and public.is_approved_coach())
  with check (coach_id = auth.uid() and public.is_approved_coach());

drop policy if exists "program days follow the program" on public.program_days;
create policy "program days follow the program" on public.program_days
  for all to authenticated
  using (exists (select 1 from public.training_programs p
                  where p.id = program_days.program_id
                    and p.coach_id = auth.uid())
         and public.is_approved_coach())
  with check (exists (select 1 from public.training_programs p
                       where p.id = program_days.program_id
                         and p.coach_id = auth.uid())
              and public.is_approved_coach());

-- Workouts and their exercises.
drop policy if exists workouts_write_owner on public.workouts;
create policy workouts_write_owner on public.workouts
  for all to authenticated
  using (coach_id = auth.uid() and public.is_approved_coach())
  with check (coach_id = auth.uid() and public.is_approved_coach());

drop policy if exists workout_exercises_write_owner on public.workout_exercises;
create policy workout_exercises_write_owner on public.workout_exercises
  for all to authenticated
  using (exists (select 1 from public.workouts w
                  where w.id = workout_exercises.workout_id
                    and w.coach_id = auth.uid())
         and public.is_approved_coach())
  with check (exists (select 1 from public.workouts w
                       where w.id = workout_exercises.workout_id
                         and w.coach_id = auth.uid())
              and public.is_approved_coach());

-- Assignments to clients.
drop policy if exists assignments_write_coach on public.workout_assignments;
create policy assignments_write_coach on public.workout_assignments
  for all to authenticated
  using (coach_id = auth.uid() and public.is_approved_coach())
  with check (coach_id = auth.uid()
              and public.is_my_client(client_id)
              and public.is_approved_coach());

-- The coach's own meal library and the plans he sells.
drop policy if exists coach_meals_owner_all on public.coach_meals;
create policy coach_meals_owner_all on public.coach_meals
  for all to authenticated
  using (coach_id = auth.uid() and public.is_approved_coach())
  with check (coach_id = auth.uid() and public.is_approved_coach());

drop policy if exists plans_write_owner on public.plans;
create policy plans_write_owner on public.plans
  for all to authenticated
  using (coach_id = auth.uid() and public.is_approved_coach())
  with check (coach_id = auth.uid() and public.is_approved_coach());
