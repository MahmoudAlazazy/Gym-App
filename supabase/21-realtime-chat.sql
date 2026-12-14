-- ============================================================
-- 21 - Realtime for chat
-- Run after schema.sql (and after 20 is fine too; order between 20 and 21 does
-- not matter).
--
-- The chat screen subscribes to chat_messages so a message from the coach lands
-- while it is open. Supabase only streams changes for tables that are in the
-- supabase_realtime publication, and schema.sql does not add chat_messages to
-- it, so without this file the screen silently falls back to reading on open.
-- Silent is the problem: the screen would look live and be stale.
--
-- Idempotent: adding a table that is already published is a no-op here rather
-- than an error.
-- ============================================================

begin;

-- ------------------------------------------------------------
-- 0. Preconditions
-- ------------------------------------------------------------
do $$
begin
  if not exists (select 1 from information_schema.tables
                  where table_schema = 'public' and table_name = 'chat_messages') then
    raise exception 'STOP: public.chat_messages is missing. Run schema.sql first.';
  end if;

  if not exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    raise exception 'STOP: the supabase_realtime publication is missing; this project is not set up for realtime.';
  end if;
end $$;

-- ------------------------------------------------------------
-- 1. Publish the table
-- ------------------------------------------------------------
do $$
begin
  if not exists (
    select 1 from pg_publication_tables
     where pubname = 'supabase_realtime'
       and schemaname = 'public'
       and tablename = 'chat_messages'
  ) then
    alter publication supabase_realtime add table public.chat_messages;
  end if;
end $$;

-- ------------------------------------------------------------
-- 2. Full row on update and delete, so a reaction or an edit arrives with the
--    data the screen needs rather than an empty record.
-- ------------------------------------------------------------
alter table public.chat_messages replica identity full;

-- ------------------------------------------------------------
-- 3. Self-check
-- ------------------------------------------------------------
do $$
declare
  v_missing text;
begin
  select string_agg(x, ', ') into v_missing
    from (
      select 'chat_messages in supabase_realtime' as x
       where not exists (
         select 1 from pg_publication_tables
          where pubname = 'supabase_realtime'
            and schemaname = 'public'
            and tablename = 'chat_messages')
      union all
      select 'chat_messages replica identity full'
       where not exists (
         select 1 from pg_class
          where oid = 'public.chat_messages'::regclass
            and relreplident = 'f')
    ) q;

  if v_missing is not null then
    raise exception 'STOP: this file did not finish: %', v_missing;
  end if;
end $$;

commit;
