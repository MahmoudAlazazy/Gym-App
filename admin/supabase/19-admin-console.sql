-- ============================================================================
-- 19 - What the admin console needs that the live project does not have yet
--
-- Run this once in the Supabase SQL editor, as the project owner. It is
-- idempotent: a second run changes nothing and raises nothing. It drops no
-- table, column or existing policy, and deletes no row. The only table it
-- alters is platform_settings, which it creates.
--
-- Why each piece exists:
--   1. is_admin()                  one helper every policy below shares.
--   2. admin read policies         the console reads profiles, coaches, plans,
--                                  subscriptions, payments, coach_applications
--                                  and client_goal_profiles. Every one of those
--                                  is party-only today, so an admin sees zero
--                                  rows. These add a permissive policy beside
--                                  the existing ones; Postgres ORs permissive
--                                  policies, so nothing a client or a coach can
--                                  do changes.
--   3. platform_settings           one row holding the two commission rates (one
--                                  for a coach subscription, one for a client
--                                  payment) and what applies to them. All of them
--                                  start null on purpose: the numbers are not
--                                  settled, and the console prints "not
--                                  configured" rather than a number it made up.
--   4. approve_coach_application   recreated with an is_admin() guard inside, so
--                                  the console's approve and reject buttons can
--                                  call it without opening it to clients.
--   5. the receipt bucket          one read policy so an admin can open the
--                                  transfer receipt an applicant uploaded. The
--                                  bucket is private and its existing policies
--                                  are for the applicant's own folder only.
--   6. two views                   monthly gross revenue, and gross per coach.
--                                  PostgREST on this project refuses aggregate
--                                  functions, so the sums live in SQL instead of
--                                  being paged through the browser.
--
-- NOT in this file on purpose: any promotion of an account. The statements for
-- that are commented out at the bottom, one to match by email and one to match
-- by phone, for the owner to run once.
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
    from unnest(array['profiles','coaches','plans','subscriptions','payments',
                      'coach_applications','client_goal_profiles']) t
   where not exists (select 1 from information_schema.tables
                      where table_schema = 'public' and table_name = t);
  if v_missing is not null then
    raise exception 'STOP: these tables are missing: %. Run schema.sql, 16-coach-applications.sql and 18-delta-goal-profile-and-met.sql first.', v_missing;
  end if;

  select string_agg(c.relname, ', ') into v_no_rls
    from pg_class c
    join pg_namespace n on n.oid = c.relnamespace
   where n.nspname = 'public'
     and c.relname in ('profiles','coaches','subscriptions','payments','coach_applications')
     and not c.relrowsecurity;
  if v_no_rls is not null then
    raise exception 'STOP: row level security is off on %. This file will not widen access to an unprotected table.', v_no_rls;
  end if;
end $$;

-- ----------------------------------------------------------------------------
-- 1. Is the signed-in user an admin?
--    security definer so a policy can call it without re-entering RLS on
--    profiles, and a fixed search_path so it cannot be redirected.
-- ----------------------------------------------------------------------------
create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select exists (
    select 1 from public.profiles p
     where p.id = auth.uid()
       and p.role = 'admin'
  );
$$;

revoke all on function public.is_admin() from public, anon;
grant execute on function public.is_admin() to authenticated;

-- ----------------------------------------------------------------------------
-- 2. Admin read policies. One permissive select policy per table, created only
--    when it is not there yet, so the file can be re-run without dropping a
--    policy that is already doing its job.
-- ----------------------------------------------------------------------------
do $$
declare
  t text;
begin
  foreach t in array array['profiles','coaches','plans','subscriptions','payments',
                           'coach_applications','client_goal_profiles'] loop
    if not exists (
      select 1 from pg_policies
       where schemaname = 'public' and tablename = t and policyname = t || '_admin_select'
    ) then
      execute format(
        'create policy %I on public.%I for select to authenticated using (public.is_admin())',
        t || '_admin_select', t
      );
    end if;
  end loop;
end $$;

-- The console shows a client's goal through the same view the app reads.
-- security_invoker means the policy above is what decides it.
grant select on public.current_goal_profile to authenticated;

-- ----------------------------------------------------------------------------
-- 2b. The private bucket the receipt goes into.
--     coach-docs is private, and its two policies were written for the applicant
--     and his own folder ("coach-docs/<user id>/..."). No policy lets a reviewer
--     read anyone else's object, so an admin cannot open a receipt today. This
--     adds exactly that, and only for an admin. The applicant's policies stay as
--     they are.
-- ----------------------------------------------------------------------------
do $$
begin
  if not exists (
    select 1 from pg_policies
     where schemaname = 'storage' and tablename = 'objects'
       and policyname = 'coach_docs_admin_read'
  ) then
    create policy coach_docs_admin_read on storage.objects
      for select to authenticated
      using (bucket_id = 'coach-docs' and public.is_admin());
  end if;
end $$;

-- ----------------------------------------------------------------------------
-- 3. The one settings row the money screens read.
--    Both rates and the basis are nullable on purpose: null means "not
--    settled", and the console prints "not configured" for it.
-- ----------------------------------------------------------------------------
create table if not exists public.platform_settings (
  id                                    text primary key default 'platform'
                                          check (id = 'platform'),
  commission_percent_coach_subscription numeric(5,2)
                                          check (commission_percent_coach_subscription is null
                                                 or (commission_percent_coach_subscription >= 0
                                                     and commission_percent_coach_subscription <= 100)),
  commission_percent_client_payment     numeric(5,2)
                                          check (commission_percent_client_payment is null
                                                 or (commission_percent_client_payment >= 0
                                                     and commission_percent_client_payment <= 100)),
  commission_basis                      text
                                          check (commission_basis is null
                                                 or commission_basis in ('coach_subscription','client_payment','both')),
  updated_at                            timestamptz not null default now(),
  updated_by                            uuid references public.profiles (id) on delete set null
);

-- Two rates, one per kind of money: the platform takes a different cut from a
-- coach's subscription than from a client's payment. Both start null because the
-- numbers are not settled, and the console prints "not configured" until they are.
-- Guarded, so a project that already ran an earlier draft of this file picks the
-- columns up without dropping anything.
alter table public.platform_settings
  add column if not exists commission_percent_coach_subscription numeric(5,2)
    check (commission_percent_coach_subscription is null
           or (commission_percent_coach_subscription >= 0 and commission_percent_coach_subscription <= 100)),
  add column if not exists commission_percent_client_payment numeric(5,2)
    check (commission_percent_client_payment is null
           or (commission_percent_client_payment >= 0 and commission_percent_client_payment <= 100));

insert into public.platform_settings (id)
values ('platform')
on conflict (id) do nothing;

alter table public.platform_settings enable row level security;

revoke all on public.platform_settings from anon, authenticated;
grant select, insert, update on public.platform_settings to authenticated;

do $$
declare
  spec record;
begin
  -- Each clause is the whole tail of the statement, in Postgres' own order:
  -- FOR <command> TO <role> USING (...) WITH CHECK (...). Building the role
  -- before the command is a syntax error, so it is never spelled that way.
  for spec in
    select * from (values
      ('platform_settings_admin_read',
       'for select to authenticated using (public.is_admin())'),
      ('platform_settings_admin_insert',
       'for insert to authenticated with check (public.is_admin() and id = ''platform'')'),
      ('platform_settings_admin_update',
       'for update to authenticated using (public.is_admin()) with check (public.is_admin() and id = ''platform'')')
    ) as v(policy_name, clause)
  loop
    if not exists (
      select 1 from pg_policies
       where schemaname = 'public' and tablename = 'platform_settings' and policyname = spec.policy_name
    ) then
      execute format('create policy %I on public.platform_settings %s', spec.policy_name, spec.clause);
    end if;
  end loop;
end $$;

-- ----------------------------------------------------------------------------
-- 4. Approve or reject an application, admin only.
--    The body is 18's function with one guard added at the top. The service
--    role keeps working, because a webhook or a script reviewing applications
--    has no auth.uid() to check.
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
  if not (public.is_admin() or auth.role() = 'service_role') then
    raise exception 'admin only' using errcode = '42501';
  end if;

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

revoke all on function public.approve_coach_application(uuid, boolean, text) from public, anon;
grant execute on function public.approve_coach_application(uuid, boolean, text) to authenticated;

-- ----------------------------------------------------------------------------
-- 6. Money views. Sums happen in SQL because PostgREST on this project refuses
--    aggregate functions. Both are security_invoker, so the admin read policy
--    on payments is what decides what they return.
-- ----------------------------------------------------------------------------
create or replace view public.platform_revenue_monthly
with (security_invoker = true) as
select date_trunc('month', p.created_at)::date as month,
       p.currency,
       sum(p.amount_cents)::bigint             as gross_cents,
       count(*)::int                           as payment_count
  from public.payments p
 where p.status = 'paid'
 group by 1, 2;

grant select on public.platform_revenue_monthly to authenticated;

create or replace view public.coach_earnings
with (security_invoker = true) as
select s.coach_id,
       p.currency,
       sum(p.amount_cents)::bigint as gross_cents,
       count(*)::int               as payment_count,
       max(p.created_at)           as last_payment_at
  from public.payments p
  join public.subscriptions s on s.id = p.subscription_id
 where p.status = 'paid'
 group by 1, 2;

grant select on public.coach_earnings to authenticated;

-- ----------------------------------------------------------------------------
-- 6. Self-check: everything this file promised is actually there.
-- ----------------------------------------------------------------------------
do $$
declare
  v_missing text;
  v_policies int;
begin
  select string_agg(x, ', ') into v_missing
    from (
      select 'is_admin()' as x
       where not exists (select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace
                          where n.nspname = 'public' and p.proname = 'is_admin')
      union all
      select 'platform_settings'
       where not exists (select 1 from information_schema.tables
                          where table_schema = 'public' and table_name = 'platform_settings')
      union all
      select 'the settings row'
       where not exists (select 1 from public.platform_settings where id = 'platform')
      union all
      select 'platform_revenue_monthly'
       where not exists (select 1 from information_schema.views
                          where table_schema = 'public' and table_name = 'platform_revenue_monthly')
      union all
      select 'coach_earnings'
       where not exists (select 1 from information_schema.views
                          where table_schema = 'public' and table_name = 'coach_earnings')
      union all
      select 'the is_admin guard in approve_coach_application'
       where not exists (select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace
                          where n.nspname = 'public' and p.proname = 'approve_coach_application'
                            and p.prosrc ilike '%is_admin%')
    ) q;
  if v_missing is not null then
    raise exception 'STOP: this file did not finish: %', v_missing;
  end if;

  select count(*) into v_policies
    from pg_policies
   where schemaname = 'public'
     and policyname in ('profiles_admin_select','coaches_admin_select','plans_admin_select',
                        'subscriptions_admin_select','payments_admin_select',
                        'coach_applications_admin_select','client_goal_profiles_admin_select');
  if v_policies <> 7 then
    raise exception 'STOP: expected 7 admin read policies, found %', v_policies;
  end if;

  if not exists (
    select 1 from pg_policies
     where schemaname = 'storage' and tablename = 'objects'
       and policyname = 'coach_docs_admin_read'
  ) then
    raise exception 'STOP: the admin read policy on the coach-docs bucket is missing';
  end if;
end $$;

commit;

-- ============================================================================
-- 7. Make his account an admin.
--
--    Everything below this line is commented out on purpose, so that pasting
--    this whole file into the SQL editor can never promote an account by
--    accident. Copy ONE statement out, drop the leading "-- ", and run it.
--
--    Nothing in the app can promote anyone: the console reads every payment and
--    every account, so the only way in is the project owner running one of these
--    once, in the SQL editor.
--
--    Both statements print the row they changed. Exactly one row should come
--    back. No row means the account was not found and nothing changed. Two rows
--    means the match was too loose: stop, run the same statement with the role
--    set back to the value you saw, and use the listing below to pick the
--    account by hand.
--
--    VARIANT A - by the email he signs in to the app with.
--    Replace the address before running.
--
--    update public.profiles p
--       set role = 'admin'
--      from auth.users u
--     where u.id = p.id
--       and lower(u.email) = lower('REPLACE-WITH-HIS-EMAIL')
--    returning p.id, p.role, u.email, p.phone, p.updated_at;
--
--    VARIANT B - by the phone number on his profile, for when he is not sure
--    which email the app account uses. The number below is the one already on
--    file; check it before running.
--
--    update public.profiles p
--       set role = 'admin'
--      from auth.users u
--     where u.id = p.id
--       and p.phone = '+201023117751'
--    returning p.id, p.role, u.email, p.phone, p.updated_at;
--
--    IF NEITHER RETURNED A ROW: list the accounts, read off the one that is
--    his, then promote that id. This lists every account on the project, so it
--    is meant for the owner, in the SQL editor, once.
--
--    select p.id, p.role, u.email, p.phone, p.created_at
--      from public.profiles p
--      join auth.users u on u.id = p.id
--     order by p.created_at;
--
--    update public.profiles set role = 'admin' where id = 'PASTE-THE-ID';
--
--    THEN CHECK IT TOOK. This one is safe to run as is: it lists the admins.
--
--    select p.id, p.role, u.email
--      from public.profiles p
--      join auth.users u on u.id = p.id
--     where p.role = 'admin';
-- ============================================================================
