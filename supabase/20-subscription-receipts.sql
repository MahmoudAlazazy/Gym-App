-- ============================================================
-- 20 - Subscription receipts: a client pays by transfer, a human reviews it
-- Run after schema.sql and 16-coach-applications.sql.
--
-- The payment gateway stays parked until he opens a Fawry merchant account.
-- What is NOT parked is the workflow: the client picks a tier, transfers the
-- money, uploads the receipt, and a row lands in public.subscriptions with
-- status = 'pending'. An admin (or the coach on that row) then approves or
-- refuses it. No card, no gateway, no automatic activation.
--
-- What this file adds, all of it idempotent:
--   1. subscriptions.receipt_path and the review columns, so the reviewer can
--      open the receipt and the client can see what happened.
--   2. 'rejected' in the status check, so a refused receipt has a state that is
--      not the same as a canceled one.
--   3. no new role helper: schema.sql already has public.my_role(), so "is this
--      caller an admin" is my_role() = 'admin' everywhere here. This file
--      deliberately does NOT define is_admin(): 19 already does, and a second
--      overload with a default argument makes a bare is_admin() ambiguous, which
--      breaks every plpgsql function that calls it.
--   4. one approval call site: public.review_subscription(subscription,
--      reviewer, decision, note). Switching who may approve is one predicate in
--      one function, not a rewrite.
--   5. the private `receipts` bucket and its policies.
--   6. admin read access to subscriptions, so the review queue can see rows that
--      are not its own.
--
-- Nothing is dropped and nothing is renamed. The paymob_* columns stay as they
-- are: they are legacy from the scaffold, the demo does not touch them, and the
-- planned integration is Fawry, not Paymob. They get generalised when the real
-- integration is written.
-- ============================================================

begin;

-- ------------------------------------------------------------
-- 0. Preconditions. Refuse rather than half-apply.
-- ------------------------------------------------------------
do $$
declare
  v_missing text;
  v_no_rls  text;
begin
  select string_agg(t, ', ') into v_missing
    from unnest(array['profiles', 'coaches', 'plans', 'subscriptions']) t
   where not exists (select 1 from information_schema.tables
                      where table_schema = 'public' and table_name = t);
  if v_missing is not null then
    raise exception 'STOP: these tables are missing: %. Run schema.sql first.', v_missing;
  end if;

  select string_agg(c.relname, ', ') into v_no_rls
    from pg_class c
    join pg_namespace n on n.oid = c.relnamespace
   where n.nspname = 'public'
     and c.relname in ('profiles', 'coaches', 'plans', 'subscriptions')
     and not c.relrowsecurity;
  if v_no_rls is not null then
    raise exception 'STOP: row level security is off on %.', v_no_rls;
  end if;
end $$;

-- ------------------------------------------------------------
-- 1. The receipt and the review, on the row the client already creates
-- ------------------------------------------------------------
alter table public.subscriptions
  add column if not exists receipt_path        text,
  add column if not exists receipt_uploaded_at timestamptz,
  add column if not exists reviewed_at         timestamptz,
  add column if not exists reviewed_by         uuid references public.profiles (id) on delete set null,
  add column if not exists review_note         text;

comment on column public.subscriptions.receipt_path is
  'Path inside the private receipts bucket: receipts/{client_id}/{file}. The reviewer opens it with a signed URL.';
comment on column public.subscriptions.reviewed_by is
  'Who approved or refused the receipt. Null while pending.';
comment on column public.subscriptions.paymob_order_id is
  'Legacy name from the scaffold. The planned payment integration is Fawry; these columns are generalised when that is written, not before.';

-- ------------------------------------------------------------
-- 2. A refused receipt is its own state, not a cancellation
-- ------------------------------------------------------------
do $$
declare
  v_con text;
begin
  select conname into v_con
    from pg_constraint
   where conrelid = 'public.subscriptions'::regclass
     and contype = 'c'
     and pg_get_constraintdef(oid) like '%pending%'
     and pg_get_constraintdef(oid) like '%past_due%';

  if v_con is not null then
    execute format('alter table public.subscriptions drop constraint %I', v_con);
  end if;

  alter table public.subscriptions
    add constraint subscriptions_status_check
    check (status in ('pending', 'active', 'past_due', 'canceled', 'expired', 'rejected'));
end $$;

-- One pending request at a time per client, so a double tap cannot leave two
-- rows for the reviewer. Refuses with a count rather than failing on the index.
do $$
declare
  v_dupes int;
begin
  select count(*) into v_dupes
    from (select client_id from public.subscriptions
           where status = 'pending' group by client_id having count(*) > 1) d;
  if v_dupes > 0 then
    raise exception
      'STOP: % client(s) have more than one pending subscription. Resolve those rows, then run this file again.', v_dupes;
  end if;
end $$;

create unique index if not exists one_pending_subscription_per_client
  on public.subscriptions (client_id) where status = 'pending';

create index if not exists subscriptions_pending_idx
  on public.subscriptions (created_at desc) where status = 'pending';

-- ------------------------------------------------------------
-- 3. No new role helper. schema.sql's public.my_role() answers it.
-- ------------------------------------------------------------

-- ------------------------------------------------------------
-- 4. The one approval call site
--    p_reviewer is passed in so the caller decides who is reviewing. Today the
--    app passes the signed-in admin and the check below is my_role() = 'admin'; when the
--    coach reviews his own clients, that predicate widens here and nowhere else.
-- ------------------------------------------------------------
create or replace function public.review_subscription(
  p_subscription uuid,
  p_reviewer     uuid,
  p_decision     text,
  p_note         text default null
)
returns public.subscriptions
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_row public.subscriptions;
begin
  if p_reviewer is null then
    raise exception 'a reviewer id is required';
  end if;

  if p_decision not in ('active', 'rejected') then
    raise exception 'decision must be active or rejected, got %', p_decision;
  end if;

  -- Who may call this. Deliberate, and stated so the two approval functions are
  -- not inconsistent by accident:
  --   * a signed-in user must be reviewing as himself (p_reviewer = auth.uid())
  --     and must be an admin;
  --   * the service role is allowed through with any p_reviewer, because the
  --     admin console and any server-side job call with the service key and have
  --     no end-user JWT. That is the same latitude approve_coach_application
  --     already gives them.
  -- Widening to "the coach approves his own clients" is one line here.
  if auth.role() is distinct from 'service_role' then
    if p_reviewer <> auth.uid() then
      raise exception 'the reviewer must be the signed-in user';
    end if;
    if public.my_role() is distinct from 'admin' then
      raise exception 'only an admin can review a subscription receipt for now';
    end if;
  end if;

  update public.subscriptions
     set status      = p_decision,
         reviewed_at = now(),
         reviewed_by = p_reviewer,
         review_note = p_note
   where id = p_subscription
     and status = 'pending'
  returning * into v_row;

  if v_row.id is null then
    raise exception 'no pending subscription with that id';
  end if;

  -- The money side of an approval: a transfer was verified by a human, so the
  -- payment row is written here, in the active branch only, and only if this
  -- subscription has no paid row yet. A second approval cannot double count.
  -- The period is not set here: schema.sql's subscription_set_period trigger
  -- fills started_at and current_period_end when status becomes active, and
  -- subscription_count_clients keeps coaches.clients_count in step.
  if p_decision = 'active' then
    insert into public.payments (subscription_id, amount_cents, currency, status, raw)
    select v_row.id, p.price_cents, p.currency, 'paid',
           jsonb_build_object(
             'source', 'transfer_receipt',
             'reviewed_by', auth.uid(),
             'reviewed_at', now(),
             'note', p_note
           )
      from public.plans p
     where p.id = v_row.plan_id
       and not exists (
         select 1 from public.payments x
          where x.subscription_id = v_row.id and x.status = 'paid'
       );
  end if;

  return v_row;
end $$;

grant execute on function public.review_subscription(uuid, uuid, text, text) to authenticated;

-- ------------------------------------------------------------
-- 5. Admin can read every subscription; the client and his coach keep theirs
-- ------------------------------------------------------------
drop policy if exists subscriptions_select_admin on public.subscriptions;
create policy subscriptions_select_admin on public.subscriptions
  for select to authenticated
  using (public.my_role() = 'admin');

-- The client writes his own pending row and nothing else. The existing policy
-- subscriptions_insert_self_pending already covers the insert; this one lets him
-- fill in the receipt on that same pending row and never touch a decided one.
drop policy if exists subscriptions_update_own_pending on public.subscriptions;
create policy subscriptions_update_own_pending on public.subscriptions
  for update to authenticated
  using (client_id = auth.uid() and status = 'pending')
  with check (client_id = auth.uid() and status = 'pending' and reviewed_at is null);

grant update (receipt_path, receipt_uploaded_at) on public.subscriptions to authenticated;

-- ------------------------------------------------------------
-- 6. The receipts bucket
--    Path convention: receipts/{client_id}/{file}.jpg
--    Private: the reviewer opens it with a signed URL, never a public link.
-- ------------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('receipts', 'receipts', false, 10485760,
        array['image/jpeg', 'image/png', 'image/webp', 'application/pdf'])
on conflict (id) do update
  set public             = excluded.public,
      file_size_limit    = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists receipts_upload_own on storage.objects;
create policy receipts_upload_own on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'receipts'
    and public.storage_owner(name) = auth.uid()
  );

drop policy if exists receipts_read_reviewer on storage.objects;
create policy receipts_read_reviewer on storage.objects
  for select to authenticated
  using (
    bucket_id = 'receipts'
    and (
      public.storage_owner(name) = auth.uid()
      or public.my_role() = 'admin'
      or public.is_my_client(public.storage_owner(name))
    )
  );

drop policy if exists receipts_delete_own on storage.objects;
create policy receipts_delete_own on storage.objects
  for delete to authenticated
  using (bucket_id = 'receipts' and public.storage_owner(name) = auth.uid());

-- ------------------------------------------------------------
-- 7. Self-check: this file either finished or it says what is missing
-- ------------------------------------------------------------
do $$
declare
  v_missing text;
begin
  select string_agg(x, ', ') into v_missing
    from (
      select 'subscriptions.receipt_path' as x
       where not exists (select 1 from information_schema.columns
                          where table_schema = 'public' and table_name = 'subscriptions'
                            and column_name = 'receipt_path')
      union all
      select 'subscriptions.reviewed_by'
       where not exists (select 1 from information_schema.columns
                          where table_schema = 'public' and table_name = 'subscriptions'
                            and column_name = 'reviewed_by')
      union all
      select 'subscriptions.review_note'
       where not exists (select 1 from information_schema.columns
                          where table_schema = 'public' and table_name = 'subscriptions'
                            and column_name = 'review_note')
      union all
      select 'status rejected'
       where not exists (select 1 from pg_constraint
                          where conrelid = 'public.subscriptions'::regclass
                            and conname = 'subscriptions_status_check'
                            and pg_get_constraintdef(oid) like '%rejected%')
      union all
      select 'one_pending_subscription_per_client'
       where not exists (select 1 from pg_indexes
                          where schemaname = 'public' and tablename = 'subscriptions'
                            and indexname = 'one_pending_subscription_per_client')
      union all
      select 'subscriptions_select_admin policy'
       where not exists (select 1 from pg_policies
                          where schemaname = 'public' and tablename = 'subscriptions'
                            and policyname = 'subscriptions_select_admin')
      union all
      select 'my_role()'
       where not exists (select 1 from pg_proc p
                           join pg_namespace n on n.oid = p.pronamespace
                          where n.nspname = 'public' and p.proname = 'my_role'
                            and pg_get_function_identity_arguments(p.oid) = '')
      union all
      select 'review_subscription()'
       where not exists (select 1 from pg_proc p
                           join pg_namespace n on n.oid = p.pronamespace
                          where n.nspname = 'public' and p.proname = 'review_subscription')
      union all
      select 'payments columns'
       where not exists (select 1 from information_schema.columns
                          where table_schema = 'public' and table_name = 'payments'
                            and column_name = 'subscription_id')
      union all
      select 'receipts bucket'
       where not exists (select 1 from storage.buckets where id = 'receipts')
      union all
      select 'receipts policies'
       where (select count(*) from pg_policies
               where schemaname = 'storage' and tablename = 'objects'
                 and policyname like 'receipts_%') < 3
    ) q;

  if v_missing is not null then
    raise exception 'STOP: this file did not finish: %', v_missing;
  end if;
end $$;

commit;
