-- ============================================================
-- 15 - Sign-up must not choose its own role
-- Run after supabase/schema.sql. Safe to re-run.
--
-- The hole: handle_new_user() read `role` out of raw_user_meta_data, which the
-- sign-up call itself sets. Anyone holding the publishable key - it ships in
-- every app - could call
--   supabase.auth.signUp(email: ..., password: ..., data: {'role': 'coach'})
-- and land in public.profiles as a coach, with a row in public.coaches, listed
-- in the coaches directory and able to receive subscriptions. A client must
-- never be able to grant himself a role.
--
-- Fix: every new account is a client. A coach is promoted deliberately, by
-- someone with the service role, through promote_to_coach().
-- ============================================================

begin;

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
  -- Role is never read from user metadata. New accounts are clients.
  insert into public.profiles (id, role, full_name, phone)
  values (new.id, 'client', v_name, v_phone)
  on conflict (id) do nothing;

  return new;
end $$;

-- Promotion is a deliberate act, not a sign-up option. Only the service role
-- (the dashboard, or a script using the secret key) may run this: the execute
-- grant is revoked from every app-facing role below.
create or replace function public.promote_to_coach(p_email text)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_id uuid;
begin
  select id into v_id from auth.users where lower(email) = lower(p_email) limit 1;
  if v_id is null then
    raise exception 'no user with email %', p_email;
  end if;

  update public.profiles set role = 'coach' where id = v_id;
  insert into public.coaches (id, headline) values (v_id, null)
  on conflict (id) do nothing;
end $$;

revoke all on function public.promote_to_coach(text) from public;
revoke all on function public.promote_to_coach(text) from anon;
revoke all on function public.promote_to_coach(text) from authenticated;

commit;
