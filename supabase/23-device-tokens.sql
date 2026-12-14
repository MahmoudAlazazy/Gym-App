-- 23 - device tokens for push notifications.
--
-- Run this after the notifications table exists (the table is created by the
-- migration that writes decisions). Nothing here touches notifications itself.
--
-- One row per phone. The token is the primary key, so re-registering the same
-- phone replaces its row instead of piling up: a phone that signs in twice must
-- not receive the same decision twice.
--
-- A user may only see and change his own rows, and the sender (the Edge
-- Function) reads the table with the service role, which bypasses RLS.

create table if not exists public.device_tokens (
  token      text primary key,
  user_id    uuid not null references public.profiles(id) on delete cascade,
  platform   text not null check (platform in ('android', 'ios')),
  updated_at timestamptz not null default now()
);

create index if not exists device_tokens_user_id_idx on public.device_tokens (user_id);

alter table public.device_tokens enable row level security;

drop policy if exists "a user reads his own tokens" on public.device_tokens;
create policy "a user reads his own tokens"
  on public.device_tokens for select
  using (user_id = auth.uid());

drop policy if exists "a user registers his own token" on public.device_tokens;
create policy "a user registers his own token"
  on public.device_tokens for insert
  with check (user_id = auth.uid());

-- A phone that changes hands re-points the token at the new user, so update is
-- allowed when the new row is his.
drop policy if exists "a user re-points his own token" on public.device_tokens;
create policy "a user re-points his own token"
  on public.device_tokens for update
  using (user_id = auth.uid())
  with check (user_id = auth.uid());

-- Sign out deletes the row, so a shared phone stops receiving the last person's
-- decisions.
drop policy if exists "a user removes his own token" on public.device_tokens;
create policy "a user removes his own token"
  on public.device_tokens for delete
  using (user_id = auth.uid());
