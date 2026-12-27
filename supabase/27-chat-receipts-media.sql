-- ============================================================
-- 27 - Chat: receipts, media and a safe retry
-- Run after schema.sql (and after 21-realtime-chat.sql, which puts
-- chat_messages in the realtime publication).
--
-- What this adds and why:
--   delivered_at   - the second tick. read_at already existed; without a
--                    delivered column the sender could only show sent or read.
--   client_token   - a token the app mints when it queues a message, unique per
--                    sender. A message queued with no connection and sent again
--                    when the network returns cannot land twice.
--   attachment_*   - the attachment columns existed for image and video only,
--                    and carried no name or size. Files are allowed now, and the
--                    name and size let the bubble say what was sent.
--   chat-media     - a private bucket for those attachments, with policies that
--                    only the two people in the conversation can read or write.
--
-- Typing needs no table: it is Supabase Realtime presence on the conversation
-- channel, which lives only while a screen is open and leaves nothing behind.
--
-- Idempotent: safe to run twice.
-- ============================================================

begin;

do $$
begin
  if not exists (select 1 from information_schema.tables
                  where table_schema = 'public' and table_name = 'chat_messages') then
    raise exception 'STOP: public.chat_messages is missing. Run schema.sql first.';
  end if;
end $$;

alter table public.chat_messages
  add column if not exists delivered_at    timestamptz,
  add column if not exists client_token    uuid,
  add column if not exists attachment_name  text,
  add column if not exists attachment_bytes bigint;

-- A retry of the same queued message is the same row, not a second one.
create unique index if not exists chat_messages_client_token_idx
  on public.chat_messages (sender_id, client_token)
  where client_token is not null;

-- Files, not only images and video.
do $$
declare
  conname_ text;
begin
  select conname into conname_
    from pg_constraint
   where conrelid = 'public.chat_messages'::regclass
     and contype = 'c'
     and pg_get_constraintdef(oid) ilike '%attachment_type%';
  if conname_ is not null then
    execute format('alter table public.chat_messages drop constraint %I', conname_);
  end if;
  alter table public.chat_messages
    add constraint chat_messages_attachment_type_check
    check (attachment_type is null or attachment_type in ('image','video','file'));
end $$;

create index if not exists chat_messages_undelivered_idx
  on public.chat_messages (client_id, coach_id, delivered_at)
  where delivered_at is null;

-- ------------------------------------------------------------
-- The attachment bucket
-- ------------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('chat-media', 'chat-media', false, 26214400,
        array['image/jpeg','image/png','image/webp','image/gif','video/mp4','video/webm',
              'application/pdf','text/plain'])
on conflict (id) do update
  set public          = excluded.public,
      file_size_limit = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

commit;

-- ------------------------------------------------------------
-- Storage policies. A file is readable by the two people in the conversation
-- it belongs to, which the app records on the message row, and by nobody else.
-- ------------------------------------------------------------
drop policy if exists chat_media_read on storage.objects;
create policy chat_media_read on storage.objects
  for select to authenticated
  using (
    bucket_id = 'chat-media'
    and exists (
      select 1 from public.chat_messages m
       where m.attachment_path = storage.objects.name
         and (m.client_id = auth.uid() or m.coach_id = auth.uid())
    )
  );

drop policy if exists chat_media_write on storage.objects;
create policy chat_media_write on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'chat-media'
    -- The file is written under the sender's own folder, so one person cannot
    -- write over another's attachment.
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists chat_media_delete on storage.objects;
create policy chat_media_delete on storage.objects
  for delete to authenticated
  using (
    bucket_id = 'chat-media'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

-- ------------------------------------------------------------
-- What landed.
-- ------------------------------------------------------------
select
  (select count(*) from information_schema.columns
    where table_schema='public' and table_name='chat_messages'
      and column_name in ('delivered_at','client_token','attachment_name','attachment_bytes')) as new_columns,
  (select count(*) from storage.buckets where id = 'chat-media') as chat_media_bucket;
