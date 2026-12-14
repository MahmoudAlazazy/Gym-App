-- ============================================================================
-- 23 - Admin account management
--
-- The console's People screen changes a role and suspends an account. None of
-- that may happen as a direct table write from the browser: the column grants on
-- profiles allow a signed-in user to update full_name, phone and avatar_url and
-- nothing else, and role is deliberately outside that list. So every change goes
-- through one of the three functions below, and the guardrails live in them,
-- where a hand-written request cannot skip them.
--
--   1. profiles.status          active or suspended, and a real block on sign-in
--   2. admin_accounts()         the list the screen reads, with emails
--   3. admin_set_role()         client, coach or admin
--   4. admin_set_status()       suspend or restore
--
-- The rules enforced here, not in the console:
--   * only an admin (or the service role) may call any of these;
--   * an admin cannot change his own role;
--   * an admin cannot suspend his own account;
--   * the last active admin cannot be demoted or suspended, so nobody can lock
--     the platform out of its own console.
--
-- Suspending also sets auth.users.banned_until, which is what actually refuses
-- the next sign-in; profiles.status is the record the console reads. Both are
-- written in the same statement path, so they cannot disagree.
--
-- Idempotent: safe to run twice.
-- ============================================================================

begin;

-- ---------------------------------------------------------------------------
-- 1. the status column
-- ---------------------------------------------------------------------------
alter table public.profiles
  add column if not exists status text not null default 'active';

do $$
begin
  if not exists (
    select 1 from pg_constraint
     where conrelid = 'public.profiles'::regclass and conname = 'profiles_status_check'
  ) then
    alter table public.profiles
      add constraint profiles_status_check check (status in ('active', 'suspended'));
  end if;
end $$;

comment on column public.profiles.status is
  'active or suspended. Suspension is applied by admin_set_status(), which also bans the sign-in.';

-- ---------------------------------------------------------------------------
-- 2. the list the People screen reads
--
-- Email lives in auth.users, which the anon key cannot read, so the console gets
-- it from here. The counters are what makes the row useful: a coach who is
-- listed, a client with a running subscription.
-- ---------------------------------------------------------------------------
create or replace function public.admin_accounts(
  p_search text default null,
  p_role   text default null,
  p_status text default null,
  p_limit  int  default 50,
  p_offset int  default 0
)
returns table (
  id                  uuid,
  full_name           text,
  email               text,
  phone               text,
  role                text,
  status              text,
  created_at          timestamptz,
  coach_listed        boolean,
  active_subscriptions int,
  total_count         int
)
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
begin
  if not (public.is_admin() or auth.role() = 'service_role') then
    raise exception 'only an admin can list accounts';
  end if;

  return query
  select p.id,
         p.full_name,
         u.email::text,
         p.phone,
         p.role,
         p.status,
         p.created_at,
         c.is_listed,
         coalesce(s.active_subs, 0)::int,
         (count(*) over ())::int
    from public.profiles p
    left join auth.users u on u.id = p.id
    left join public.coaches c on c.id = p.id
    left join lateral (
      select count(*)::int as active_subs
        from public.subscriptions sub
       where sub.client_id = p.id and sub.status = 'active'
    ) s on true
   where (p_search is null or btrim(p_search) = ''
          or p.full_name ilike '%' || btrim(p_search) || '%'
          or u.email ilike '%' || btrim(p_search) || '%')
     and (p_role is null or p.role = p_role)
     and (p_status is null or p.status = p_status)
   order by p.created_at desc
   limit greatest(1, least(coalesce(p_limit, 50), 200))
  offset greatest(coalesce(p_offset, 0), 0);
end $$;

-- ---------------------------------------------------------------------------
-- 3. role changes
-- ---------------------------------------------------------------------------
create or replace function public.admin_set_role(p_user uuid, p_role text)
returns public.profiles
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_actor     uuid := auth.uid();
  v_row       public.profiles;
  v_others    int;
begin
  if not (public.is_admin() or auth.role() = 'service_role') then
    raise exception 'only an admin can change a role';
  end if;

  if p_role is null or p_role not in ('client', 'coach', 'admin') then
    raise exception 'role must be client, coach or admin, got %', p_role;
  end if;

  select * into v_row from public.profiles where id = p_user for update;
  if not found then
    raise exception 'no account with that id';
  end if;

  if auth.role() is distinct from 'service_role' and p_user = v_actor then
    raise exception 'you cannot change your own role';
  end if;

  if v_row.role = p_role then
    return v_row;
  end if;

  if v_row.role = 'admin' and p_role <> 'admin' then
    select count(*) into v_others
      from public.profiles
     where role = 'admin' and status = 'active' and id <> p_user;
    if v_others = 0 then
      raise exception 'that is the last active admin, so the role cannot change';
    end if;
  end if;

  update public.profiles set role = p_role where id = p_user returning * into v_row;

  if p_role = 'coach' then
    -- a coach with no directory row cannot be published or subscribed to; the
    -- row starts unlisted so he publishes it himself.
    insert into public.coaches (id, is_listed) values (p_user, false)
    on conflict (id) do nothing;
  else
    -- not a coach any more: out of the marketplace. Plans and subscriptions are
    -- left alone on purpose; closing them is a money decision, not a role edit.
    update public.coaches set is_listed = false where id = p_user and is_listed;
  end if;

  return v_row;
end $$;

-- ---------------------------------------------------------------------------
-- 4. suspend and restore
-- ---------------------------------------------------------------------------
create or replace function public.admin_set_status(p_user uuid, p_suspended boolean)
returns public.profiles
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_actor  uuid := auth.uid();
  v_row    public.profiles;
  v_others int;
begin
  if not (public.is_admin() or auth.role() = 'service_role') then
    raise exception 'only an admin can suspend an account';
  end if;

  if p_suspended is null then
    raise exception 'say whether the account should be suspended';
  end if;

  select * into v_row from public.profiles where id = p_user for update;
  if not found then
    raise exception 'no account with that id';
  end if;

  if p_suspended and auth.role() is distinct from 'service_role' and p_user = v_actor then
    raise exception 'you cannot suspend your own account';
  end if;

  if p_suspended and v_row.role = 'admin' then
    select count(*) into v_others
      from public.profiles
     where role = 'admin' and status = 'active' and id <> p_user;
    if v_others = 0 then
      raise exception 'that is the last active admin, so it cannot be suspended';
    end if;
  end if;

  update public.profiles
     set status = case when p_suspended then 'suspended' else 'active' end
   where id = p_user
  returning * into v_row;

  -- the block itself: GoTrue refuses a sign-in while banned_until is in the future
  update auth.users
     set banned_until = case when p_suspended then now() + interval '100 years' else null end
   where id = p_user;

  if p_suspended then
    update public.coaches set is_listed = false where id = p_user and is_listed;
  end if;

  return v_row;
end $$;

-- ---------------------------------------------------------------------------
-- 5. who may call them
-- ---------------------------------------------------------------------------
revoke all on function public.admin_accounts(text, text, text, int, int) from public, anon;
revoke all on function public.admin_set_role(uuid, text) from public, anon;
revoke all on function public.admin_set_status(uuid, boolean) from public, anon;
grant execute on function public.admin_accounts(text, text, text, int, int) to authenticated, service_role;
grant execute on function public.admin_set_role(uuid, text) to authenticated, service_role;
grant execute on function public.admin_set_status(uuid, boolean) to authenticated, service_role;

-- ---------------------------------------------------------------------------
-- 6. self-check: every piece has to exist after a run
-- ---------------------------------------------------------------------------
do $$
declare
  missing text[] := '{}';
begin
  if not exists (select 1 from information_schema.columns
                  where table_schema = 'public' and table_name = 'profiles' and column_name = 'status') then
    missing := missing || 'profiles.status';
  end if;
  if not exists (select 1 from pg_constraint
                  where conrelid = 'public.profiles'::regclass and conname = 'profiles_status_check') then
    missing := missing || 'profiles_status_check';
  end if;
  if not exists (select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace
                  where n.nspname = 'public' and p.proname = 'admin_accounts') then
    missing := missing || 'admin_accounts()';
  end if;
  if not exists (select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace
                  where n.nspname = 'public' and p.proname = 'admin_set_role') then
    missing := missing || 'admin_set_role()';
  end if;
  if not exists (select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace
                  where n.nspname = 'public' and p.proname = 'admin_set_status') then
    missing := missing || 'admin_set_status()';
  end if;
  if not exists (select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace
                  where n.nspname = 'public' and p.proname = 'admin_set_role'
                    and p.prosrc ilike '%you cannot change your own role%') then
    missing := missing || 'the self-demotion guard';
  end if;
  if not exists (select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace
                  where n.nspname = 'public' and p.proname = 'admin_set_status'
                    and p.prosrc ilike '%banned_until%') then
    missing := missing || 'the sign-in ban';
  end if;

  if array_length(missing, 1) > 0 then
    raise exception 'file 23 did not finish: %', array_to_string(missing, ', ');
  end if;

  raise notice 'file 23 ok: profiles.status, the three functions and their guards are in place';
end $$;

commit;
