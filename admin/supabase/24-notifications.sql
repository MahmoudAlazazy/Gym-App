-- ============================================================================
-- 24 - Notifications: the app's list, the decisions, and the admin's messages
--
-- One table the app already reads. Two kinds of writer:
--   * the two functions that make a decision (approve/refuse an application,
--     approve/refuse a subscription receipt), writing in the same transaction;
--   * an admin, from the console, inserting an announcement row with his own
--     authenticated session.
--
-- The app's contract, line by line, and where this file satisfies it:
--
--   select id, kind, title, body, application_id, subscription_id, read_at,
--          created_at from notifications order by created_at desc limit 50
--     -> every one of those columns exists, with those types.
--
--   realtime: subscribed with id as primary key, ordered by created_at desc
--     -> id is the primary key, and the table is added to the
--        supabase_realtime publication below.
--
--   kind values it recognises: announcement, application_approved,
--   application_rejected, subscription_approved, subscription_rejected
--     -> the check constraint allows exactly those five.
--
--   an announcement: the admin's text is body; the app writes its own heading
--   in the user's language, and does not read title for this kind
--     -> title is nullable, and an announcement is written with title = null.
--        Nothing invents a heading for the admin.
--
--   mark read: update notifications set read_at = ... where id = ...
--     -> the update policy is own-rows only and the column grant is read_at.
--
--   anything else in kind still renders from the row's own title and body
--     -> title and body stay populated on the decision rows.
--
-- Two rules this file is built around:
--   * a decision that fails leaves no notification, because the insert is in
--     the same transaction and runs after the decision is written;
--   * a notification never makes a decision fail, because the insert sits in an
--     exception block that swallows its own error. The decision has already been
--     saved by then; losing a message is the smaller harm and it is logged as a
--     warning rather than raised.
--
-- Who writes it:
--   * the two decision functions below, security definer, in the decision's own
--     transaction;
--   * an admin, from the console, inserting an announcement row with his own
--     authenticated session. That is one column-level insert grant and one
--     policy: is_admin(), kind = 'announcement', title null. Nothing else.
--
-- An admin also gets to read announcement rows (never other people's decision
-- messages), which is what the console's sent list is built from.
--
-- Idempotent: safe to run on a project that has never seen it, and safe to run
-- again on a project that ran an earlier version of this file.
-- ============================================================================

begin;

-- ---------------------------------------------------------------------------
-- 1. the table
-- ---------------------------------------------------------------------------
create table if not exists public.notifications (
  id              uuid primary key default gen_random_uuid(),
  user_id         uuid not null references public.profiles (id) on delete cascade,
  kind            text not null,
  title           text,
  body            text,
  application_id  uuid references public.coach_applications (id) on delete cascade,
  subscription_id uuid references public.subscriptions (id) on delete cascade,
  batch_id        uuid,
  read_at         timestamptz,
  created_at      timestamptz not null default now()
);

create index if not exists notifications_user_created_idx
  on public.notifications (user_id, created_at desc);

create index if not exists notifications_unread_idx
  on public.notifications (user_id) where read_at is null;

-- ---------------------------------------------------------------------------
-- 1b. bring an earlier version of the table in line
--
-- An earlier copy of this file had title not null and a kind check with the four
-- decision kinds only. Both are altered here, so running this file on his
-- project is the whole migration, with nothing to remember and nothing to undo.
-- ---------------------------------------------------------------------------
alter table public.notifications alter column title drop not null;
alter table public.notifications add column if not exists batch_id uuid;

create index if not exists notifications_batch_idx
  on public.notifications (batch_id)
  where batch_id is not null;

do $$
declare
  c record;
begin
  for c in
    select conname
      from pg_constraint
     where conrelid = 'public.notifications'::regclass
       and contype = 'c'
       and pg_get_constraintdef(oid) ilike '%kind%'
  loop
    execute format('alter table public.notifications drop constraint %I', c.conname);
  end loop;
end $$;

alter table public.notifications
  add constraint notifications_kind_check
  check (kind in (
    'announcement',
    'application_approved',
    'application_rejected',
    'subscription_approved',
    'subscription_rejected'
  ));

comment on table public.notifications is
  'Messages for one user. Written only by approve_coach_application(), review_subscription(), or an admin sending an announcement.';
comment on column public.notifications.kind is
  'What happened. The app localises on this and uses title/body as the fallback text.';
comment on column public.notifications.title is
  'The heading the app falls back to. Null on an announcement: the app writes its own heading for that kind.';
comment on column public.notifications.batch_id is
  'One uuid per announcement send, so a send to everyone is one line in the console. Null on decision rows.';

-- ---------------------------------------------------------------------------
-- 2. realtime
--
-- The app subscribes to this table and moves the list and the badge without a
-- reopen. Without the table in the publication it still works, but only on
-- reopen, which reads as broken.
-- ---------------------------------------------------------------------------
do $$
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime')
     and not exists (
       select 1 from pg_publication_tables
        where pubname = 'supabase_realtime'
          and schemaname = 'public'
          and tablename = 'notifications'
     ) then
    alter publication supabase_realtime add table public.notifications;
  end if;
end $$;

-- ---------------------------------------------------------------------------
-- 3. who may do what
--
-- Read and mark-as-read, own rows only, for everyone including an admin: a
-- notification is a private message, not platform data. No insert, no delete,
-- no update of anything but read_at.
-- ---------------------------------------------------------------------------
alter table public.notifications enable row level security;

revoke all on public.notifications from public, anon, authenticated;
grant select on public.notifications to authenticated;
grant update (read_at) on public.notifications to authenticated;

-- An admin writes an announcement row from the console with his own session.
-- The grant names the five columns the console sends, so created_at, read_at,
-- application_id and subscription_id cannot be set by hand, and there is no
-- table-level insert grant for anyone.
grant insert (user_id, kind, title, body, batch_id) on public.notifications to authenticated;

drop policy if exists notifications_select_own on public.notifications;
create policy notifications_select_own on public.notifications
  for select to authenticated
  using (user_id = auth.uid());

drop policy if exists notifications_mark_read_own on public.notifications;
create policy notifications_mark_read_own on public.notifications
  for update to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid());

-- The smallest insert an admin needs to send a message: he must be an admin, the
-- row must be an announcement, and it must carry no heading. He cannot write a
-- decision message, cannot write for a kind the app localises, and cannot set a
-- title.
drop policy if exists notifications_admin_send_announcement on public.notifications;
create policy notifications_admin_send_announcement on public.notifications
  for insert to authenticated
  with check (public.is_admin() and kind = 'announcement' and title is null);

-- The sent list: an admin reads announcement rows, his own or anyone's. Other
-- people's decision messages stay private.
drop policy if exists notifications_admin_read_announcements on public.notifications;
create policy notifications_admin_read_announcements on public.notifications
  for select to authenticated
  using (public.is_admin() and kind = 'announcement');

-- ---------------------------------------------------------------------------
-- 4a. approve_coach_application, with the message inside it
-- ---------------------------------------------------------------------------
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

    begin
      insert into public.notifications (user_id, kind, title, body, application_id)
      values (v_user, 'application_approved',
              'Your coach application was approved',
              'Your profile is a coach account now. Publish your listing when you are ready.',
              p_application);
    exception when others then
      raise warning 'notification for application % was not written: %', p_application, sqlerrm;
    end;

    return 'approved';
  end if;

  update public.coach_applications
     set status = 'rejected', reviewed_at = now(), reviewed_by = auth.uid(),
         review_note = p_note
   where id = p_application;

  perform set_config('app.coach_approval', 'off', true);

  begin
    insert into public.notifications (user_id, kind, title, body, application_id)
    values (v_user, 'application_rejected',
            'Your coach application was not approved',
            coalesce(p_note, 'The application is closed. You can apply again later.'),
            p_application);
  exception when others then
    raise warning 'notification for application % was not written: %', p_application, sqlerrm;
  end;

  return 'rejected';
end $$;

revoke all on function public.approve_coach_application(uuid, boolean, text) from public, anon;
grant execute on function public.approve_coach_application(uuid, boolean, text) to authenticated;

-- ---------------------------------------------------------------------------
-- 4b. review_subscription, with the message inside it
-- ---------------------------------------------------------------------------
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

  -- Who may call this:
  --   * a signed-in user must be reviewing as himself (p_reviewer = auth.uid())
  --     and must be an admin;
  --   * the service role is allowed through with any p_reviewer, because the
  --     admin console and any server-side job call with the service key and have
  --     no end-user JWT. That is the same latitude approve_coach_application
  --     already gives them.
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

  begin
    insert into public.notifications (user_id, kind, title, body, subscription_id)
    values (v_row.client_id,
            case when p_decision = 'active' then 'subscription_approved' else 'subscription_rejected' end,
            case when p_decision = 'active' then 'Your subscription is active'
                 else 'Your receipt was refused' end,
            case when p_decision = 'active' then 'Your transfer was confirmed and the subscription started.'
                 else coalesce(p_note, 'The receipt did not match the plan. Upload a new one.') end,
            v_row.id);
  exception when others then
    raise warning 'notification for subscription % was not written: %', p_subscription, sqlerrm;
  end;

  return v_row;
end $$;

revoke all on function public.review_subscription(uuid, uuid, text, text) from public, anon;
grant execute on function public.review_subscription(uuid, uuid, text, text) to authenticated;

-- ---------------------------------------------------------------------------
-- 6. self-check
--
-- Every line of the app's contract that this file is responsible for, checked
-- on the database that just ran it.
-- ---------------------------------------------------------------------------
do $$
declare
  missing text[] := '{}';
begin
  if not exists (select 1 from information_schema.tables
                  where table_schema = 'public' and table_name = 'notifications') then
    missing := missing || 'public.notifications';
  end if;

  if not exists (select 1 from pg_constraint
                  where conrelid = 'public.notifications'::regclass and contype = 'p') then
    missing := missing || 'the primary key on id';
  end if;

  if exists (select 1 from information_schema.columns
              where table_schema = 'public' and table_name = 'notifications'
                and column_name = 'title' and is_nullable = 'NO') then
    missing := missing || 'title is still not null';
  end if;

  if not exists (select 1 from information_schema.columns
                  where table_schema = 'public' and table_name = 'notifications'
                    and column_name = 'batch_id') then
    missing := missing || 'the batch_id column';
  end if;

  if not exists (select 1 from pg_constraint
                  where conrelid = 'public.notifications'::regclass
                    and contype = 'c'
                    and pg_get_constraintdef(oid) ilike '%announcement%') then
    missing := missing || 'the kind check that allows announcement';
  end if;

  if exists (select 1 from pg_publication where pubname = 'supabase_realtime')
     and not exists (select 1 from pg_publication_tables
                      where pubname = 'supabase_realtime'
                        and schemaname = 'public'
                        and tablename = 'notifications') then
    missing := missing || 'the table in the supabase_realtime publication';
  end if;

  if not (select relrowsecurity from pg_class where oid = 'public.notifications'::regclass) then
    missing := missing || 'row level security on notifications';
  end if;

  if (select count(*) from pg_policies
       where schemaname = 'public' and tablename = 'notifications') <> 4 then
    missing := missing || 'the four policies (own read, own read_at, admin send, admin read)';
  end if;

  if not exists (select 1 from pg_policies
                  where schemaname = 'public' and tablename = 'notifications'
                    and cmd = 'INSERT'
                    and with_check ilike '%is_admin()%'
                    and with_check ilike '%announcement%') then
    missing := missing || 'the admin-only insert policy for an announcement';
  end if;

  if exists (select 1 from pg_policies
              where schemaname = 'public' and tablename = 'notifications'
                and cmd in ('DELETE', 'ALL')) then
    missing := missing || 'a delete policy that should not exist';
  end if;

  if has_table_privilege('authenticated', 'public.notifications', 'INSERT') then
    missing := missing || 'a table-level insert grant that should not exist';
  end if;

  if not has_column_privilege('authenticated', 'public.notifications', 'user_id', 'INSERT') then
    missing := missing || 'the column insert grant the console needs';
  end if;

  if has_column_privilege('authenticated', 'public.notifications', 'created_at', 'INSERT') then
    missing := missing || 'an insert grant on a column the console must not set';
  end if;

  if has_table_privilege('authenticated', 'public.notifications', 'DELETE') then
    missing := missing || 'a delete grant to authenticated';
  end if;

  if not has_table_privilege('authenticated', 'public.notifications', 'SELECT') then
    missing := missing || 'the select grant';
  end if;

  if not has_column_privilege('authenticated', 'public.notifications', 'read_at', 'UPDATE') then
    missing := missing || 'the update grant on read_at';
  end if;

  if not exists (select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace
                  where n.nspname = 'public' and p.proname = 'approve_coach_application'
                    and p.prosrc ilike '%insert into public.notifications%') then
    missing := missing || 'the insert in approve_coach_application';
  end if;

  if not exists (select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace
                  where n.nspname = 'public' and p.proname = 'review_subscription'
                    and p.prosrc ilike '%insert into public.notifications%') then
    missing := missing || 'the insert in review_subscription';
  end if;

  if not exists (select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace
                  where n.nspname = 'public' and p.proname = 'approve_coach_application'
                    and p.prosrc ilike '%exception when others%') then
    missing := missing || 'the guard that keeps a message from failing a decision';
  end if;

  if array_length(missing, 1) > 0 then
    raise exception 'STOP: file 24 did not finish: %', array_to_string(missing, ', ');
  end if;

  raise notice 'file 24 ok: the table, realtime, the four policies, the column grant and both decisions';
end $$;

commit;
