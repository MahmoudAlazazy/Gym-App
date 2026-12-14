-- ============================================================
-- 28 - Chat: let the receiver write delivered_at
-- Run after 27-chat-receipts-media.sql.
--
-- 27 added the delivered_at column, but schema.sql only granted
--   update (read_at)
-- to authenticated, so the second tick could never be written: the column
-- existed and no one but the service role could set it. This adds the grant and
-- the same party check the read receipt already has.
--
-- The sender must not be able to mark his own message delivered, so the policy
-- requires the row to be someone else's: sender_id <> auth.uid().
--
-- Idempotent: safe to run twice.
-- ============================================================

begin;

do $$
begin
  if not exists (select 1 from information_schema.columns
                  where table_schema = 'public' and table_name = 'chat_messages'
                    and column_name = 'delivered_at') then
    raise exception 'STOP: chat_messages.delivered_at is missing. Run 27-chat-receipts-media.sql first.';
  end if;
end $$;

grant update (delivered_at) on public.chat_messages to authenticated;

drop policy if exists chat_update_delivered on public.chat_messages;
create policy chat_update_delivered on public.chat_messages
  for update to authenticated
  using (
    (client_id = auth.uid() or coach_id = auth.uid())
    and sender_id <> auth.uid()
  )
  with check (
    (client_id = auth.uid() or coach_id = auth.uid())
    and sender_id <> auth.uid()
  );

-- Reading a thread and marking it read is one act; the app sets read_at on the
-- other person's messages only, for the same reason.
drop policy if exists chat_update_read on public.chat_messages;
create policy chat_update_read on public.chat_messages
  for update to authenticated
  using (
    (client_id = auth.uid() or coach_id = auth.uid())
    and sender_id <> auth.uid()
  )
  with check (
    (client_id = auth.uid() or coach_id = auth.uid())
    and sender_id <> auth.uid()
  );

-- ------------------------------------------------------------
-- What landed.
-- ------------------------------------------------------------
select
  (select count(*) from information_schema.role_column_grants
    where table_name = 'chat_messages' and column_name = 'delivered_at'
      and grantee = 'authenticated' and privilege_type = 'UPDATE') as delivered_grant,
  (select count(*) from pg_policies
    where schemaname = 'public' and tablename = 'chat_messages'
      and policyname in ('chat_update_delivered','chat_update_read')) as update_policies;

commit;
