-- ============================================================================
-- 25 - last_seen_at: when a person last opened the app
--
-- The console shows a "آخر نشاط" column for every client and coach. Until this
-- column exists, that column is worked out from what the person actually did in
-- the database - the last workout he logged, meal photo, clip or message - and
-- the console labels it activity rather than a visit, because that is what it is.
--
-- This file only adds the column. Nothing writes it yet: the two apps do, on
-- launch, with one line each, and that is their change to make. Until they do,
-- the column stays null and the console keeps using the derived activity, so
-- nothing on screen becomes a lie in the meantime.
--
-- The read side needs nothing new: profiles is already readable by the admin
-- (19-admin-console.sql) and by a coach for his own clients (can_view_profile).
--
-- Idempotent: safe to run twice.
-- ============================================================================

begin;

alter table public.profiles
  add column if not exists last_seen_at timestamptz;

comment on column public.profiles.last_seen_at is
  'When the person last opened one of the apps. Null until the apps write it; the console falls back to derived activity.';

do $$
begin
  if not exists (
    select 1 from information_schema.columns
     where table_schema = 'public' and table_name = 'profiles' and column_name = 'last_seen_at'
  ) then
    raise exception 'STOP: file 25 did not add public.profiles.last_seen_at';
  end if;

  raise notice 'file 25 ok: profiles.last_seen_at exists (null until the apps write it)';
end $$;

commit;
