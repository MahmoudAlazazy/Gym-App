-- 24 - the notifications the app reads.
--
-- One row is one line in his list and one line on his badge. Four of the kinds
-- are decisions on something he asked for (a coach application, a receipt).
-- The fifth is a message the admin wrote: one block of text, no separate title,
-- shown under a heading the app writes itself.
--
-- The app reads exactly these columns and no others:
--   id, kind, title, body, application_id, subscription_id, read_at, created_at
--
-- Writing: a decision is written by whatever approves the thing (the Edge
-- Function or a console using the service role, which bypasses RLS). He never
-- inserts his own rows, so there is no insert policy for him. He may only read
-- his own rows and only ever change read_at on them.

create table if not exists public.notifications (
  id              uuid primary key default gen_random_uuid(),
  user_id         uuid not null references public.profiles(id) on delete cascade,
  kind            text not null check (kind in (
                    'announcement',
                    'application_approved',
                    'application_rejected',
                    'subscription_approved',
                    'subscription_rejected'
                  )),
  -- The English fallback a client with an unknown kind can still show. For an
  -- announcement it is null: the admin's words are in body, and the app writes
  -- its own heading.
  title           text,
  body            text,
  application_id  uuid references public.coach_applications(id) on delete set null,
  subscription_id uuid references public.subscriptions(id) on delete set null,
  read_at         timestamptz,
  created_at      timestamptz not null default now(),

  -- An announcement with nothing in it would be a blank line in his list.
  constraint announcement_has_text check (
    kind <> 'announcement' or (body is not null and length(btrim(body)) > 0)
  )
);

create index if not exists notifications_user_created_idx
  on public.notifications (user_id, created_at desc);

-- The badge counts unread rows, and that is the query he runs most.
create index if not exists notifications_user_unread_idx
  on public.notifications (user_id) where read_at is null;

alter table public.notifications enable row level security;

drop policy if exists "a user reads his own notifications" on public.notifications;
create policy "a user reads his own notifications"
  on public.notifications for select
  using (user_id = auth.uid());

-- Only read_at moves, and only on his own row. The row itself is not his to
-- rewrite, so the update is limited to the column he is allowed to touch.
drop policy if exists "a user marks his own notification read" on public.notifications;
create policy "a user marks his own notification read"
  on public.notifications for update
  using (user_id = auth.uid())
  with check (user_id = auth.uid());

revoke update on public.notifications from authenticated;
grant update (read_at) on public.notifications to authenticated;

-- The list and the badge follow the table while the app is open, which needs
-- the table in the realtime publication.
do $$
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime')
     and not exists (
       select 1 from pg_publication_tables
       where pubname = 'supabase_realtime'
         and schemaname = 'public'
         and tablename = 'notifications'
     )
  then
    alter publication supabase_realtime add table public.notifications;
  end if;
end $$;

comment on column public.notifications.kind is
  'announcement = a message the admin wrote; the other four are decisions.';
