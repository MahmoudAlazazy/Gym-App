-- ============================================================
-- 14 - Exercise media: the clip bucket and the media columns
-- Run after supabase/schema.sql.
--
-- The app never bundles exercise clips. They live in a private bucket and are
-- fetched with a signed URL when the screen opens. Resolution order on screen:
--   clip (this bucket)  ->  still (RepDB, bundled asset)  ->  muscle map
-- so the media area is never empty and never shows a broken picture.
-- ============================================================

begin;

alter table public.exercise_catalogue
  add column if not exists clip_path        text,
  add column if not exists clip_kind        text check (clip_kind in ('gif','webp','mp4','webm')),
  add column if not exists still_path       text,          -- bundled asset path or storage path
  add column if not exists media_source     text,          -- 'repdb' | 'coach' | 'owner'
  add column if not exists media_license    text,
  add column if not exists media_attribution text;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values
  ('exercise-media', 'exercise-media', false, 26214400,
   array['image/gif','image/webp','video/mp4','video/webm'])
on conflict (id) do update
  set public             = excluded.public,
      file_size_limit    = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

-- Path convention, so a file always says what it is:
--   exercises/<catalogue id>/<catalogue id>.<gif|webp|mp4>
-- Nothing is written under a name that is not a catalogue id, which is why the
-- match pipeline must resolve a file to an id before it uploads anything.

-- Read: any signed-in user, because the catalogue is shared reference data.
drop policy if exists exercise_media_read on storage.objects;
create policy exercise_media_read on storage.objects
  for select to authenticated
  using (bucket_id = 'exercise-media');

-- Write: coaches only. A clip is content the coach owns or is licensed to use.
drop policy if exists exercise_media_write on storage.objects;
create policy exercise_media_write on storage.objects
  for insert to authenticated
  with check (bucket_id = 'exercise-media' and public.my_role() = 'coach');

drop policy if exists exercise_media_update on storage.objects;
create policy exercise_media_update on storage.objects
  for update to authenticated
  using (bucket_id = 'exercise-media' and public.my_role() = 'coach')
  with check (bucket_id = 'exercise-media' and public.my_role() = 'coach');

drop policy if exists exercise_media_delete on storage.objects;
create policy exercise_media_delete on storage.objects
  for delete to authenticated
  using (bucket_id = 'exercise-media' and public.my_role() = 'coach');

commit;
