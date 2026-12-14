-- ============================================================================
-- 21 - Admin read on the client receipt bucket
--
-- The add-on to 20-subscription-receipts.sql, which is the app-side task's file
-- and owns the columns, the bucket, the status value and review_subscription().
-- This file owns one thing: letting an admin open a receipt he did not upload.
--
-- Run it after 20, in the Supabase SQL editor, as the project owner. Idempotent:
-- a second run changes nothing and raises nothing. It creates no table, drops
-- nothing, and deletes no row.
--
-- Why it is needed: the bucket's policies are written for the client's own
-- folder ("receipts/<client id>/..."), the same way coach-docs was before
-- 19-admin-console.sql. No policy lets anyone else read that object, so without
-- this the review queue can list a pending subscription and cannot show the
-- picture it is asking the admin to judge.
--
-- It is written to add nothing if 20 already grants an admin read on that
-- bucket, whatever that policy is called and however it spells the admin check
-- (is_admin(), my_role() = 'admin', or anything else with admin in it), so the
-- two files cannot produce two policies doing the same job. As it happens 20
-- does grant it, in receipts_read_reviewer, so on this project this file adds
-- no policy at all: it is the guard for a project where 20 was trimmed.
-- ============================================================================

begin;

-- ----------------------------------------------------------------------------
-- 0. Preconditions: refuse rather than guess that 20 has been run.
-- ----------------------------------------------------------------------------
do $$
declare
  v_missing text;
  v_check   text;
begin
  select string_agg(c, ', ') into v_missing
    from unnest(array['receipt_path', 'receipt_uploaded_at', 'reviewed_by',
                      'reviewed_at', 'review_note']) c
   where not exists (
     select 1 from information_schema.columns
      where table_schema = 'public'
        and table_name = 'subscriptions'
        and column_name = c);
  if v_missing is not null then
    raise exception 'STOP: subscriptions is missing %. Run 20-subscription-receipts.sql first.', v_missing;
  end if;

  if not exists (select 1 from storage.buckets where id = 'receipts') then
    raise exception 'STOP: there is no private bucket called receipts. Run 20-subscription-receipts.sql first.';
  end if;

  select pg_get_constraintdef(oid) into v_check
    from pg_constraint
   where conrelid = 'public.subscriptions'::regclass
     and contype = 'c'
     and pg_get_constraintdef(oid) ilike '%status%'
   limit 1;
  if v_check is null or v_check not ilike '%rejected%' then
    raise exception 'STOP: subscriptions.status does not accept rejected yet. Run 20-subscription-receipts.sql first.';
  end if;

  if to_regprocedure('public.review_subscription(uuid, uuid, text, text)') is null then
    raise exception 'STOP: public.review_subscription(uuid, uuid, text, text) is missing. Run 20-subscription-receipts.sql first.';
  end if;

  if to_regprocedure('public.is_admin()') is null
     and to_regprocedure('public.is_admin(uuid)') is null then
    raise exception 'STOP: public.is_admin() is missing. Run 19-admin-console.sql first.';
  end if;

  -- Two versions of is_admin() in the same schema make a bare is_admin() call
  -- ambiguous, and every policy written before this one calls it that way.
  -- Not fatal for this file, which spells its call out, but worth saying out
  -- loud in the SQL editor.
  if to_regprocedure('public.is_admin()') is not null
     and to_regprocedure('public.is_admin(uuid)') is not null then
    raise notice 'Both is_admin() and is_admin(uuid) exist. A bare is_admin() call is ambiguous in Postgres, so the policies from 19-admin-console.sql will fail until one of the two is dropped. This file works either way because it calls is_admin(auth.uid()).';
  end if;
end $$;

-- ----------------------------------------------------------------------------
-- 1. The admin read policy, added only if nothing on storage.objects already
--    grants an admin a select on this bucket. Found by what the policy says,
--    not by its name, so a policy 20 already wrote under any name is left
--    alone.
-- ----------------------------------------------------------------------------
do $$
declare
  v_exists boolean;
  v_call   text;
begin
  select exists (
    select 1
      from pg_policies
     where schemaname = 'storage'
       and tablename = 'objects'
       and cmd = 'SELECT'
       and coalesce(qual, '') ilike '%receipts%'
       and coalesce(qual, '') ilike '%admin%'
  ) into v_exists;

  if not v_exists then
    -- Spell the call out. is_admin(auth.uid()) works whether the project has
    -- 19's is_admin(), 20's is_admin(uuid default auth.uid()), or both.
    if to_regprocedure('public.is_admin(uuid)') is not null then
      v_call := 'public.is_admin(auth.uid())';
    else
      v_call := 'public.is_admin()';
    end if;

    execute format(
      'create policy receipts_admin_read on storage.objects for select to authenticated using (bucket_id = %L and %s)',
      'receipts', v_call
    );
  end if;
end $$;

-- ----------------------------------------------------------------------------
-- 2. The console calls review_subscription() as a signed-in admin, so that role
--    needs execute on it. Granted here so a missing grant is not discovered as
--    "permission denied for function" on the first click. Harmless if 20
--    already granted it: the function itself refuses anyone who is not an admin.
-- ----------------------------------------------------------------------------
grant execute on function public.review_subscription(uuid, uuid, text, text) to authenticated;

-- ----------------------------------------------------------------------------
-- 3. Self-check.
-- ----------------------------------------------------------------------------
do $$
begin
  if not exists (
    select 1
      from pg_policies
     where schemaname = 'storage'
       and tablename = 'objects'
       and cmd = 'SELECT'
       and coalesce(qual, '') ilike '%receipts%'
       and coalesce(qual, '') ilike '%admin%'
  ) then
    raise exception 'STOP: no policy lets an admin read a receipt in the receipts bucket';
  end if;

  if not has_function_privilege('authenticated',
        'public.review_subscription(uuid, uuid, text, text)', 'EXECUTE') then
    raise exception 'STOP: authenticated cannot execute review_subscription';
  end if;
end $$;

commit;
