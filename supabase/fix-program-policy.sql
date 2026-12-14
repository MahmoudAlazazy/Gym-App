-- Fix for "infinite recursion detected in policy for relation training_programs".
-- Paste this once; it is safe to run again.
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
