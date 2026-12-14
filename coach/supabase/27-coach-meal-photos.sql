-- ============================================================
-- 27 - Coach meal photos
-- Run after schema.sql, 13-meals.sql and 26-meal-library.sql.
--
-- The coach app's meal library stores a photo per meal in `coach_meals.photo_path`.
-- This file creates the private bucket those paths live in, and the policies
-- that decide who may read and write them:
--   * a coach writes and reads only inside his own folder, named by his user id
--   * a client on an active subscription to that coach may read his photos
--   * nobody else may read them, and the bucket is not public
--
-- Idempotent: safe to run twice. The bucket insert does nothing when it exists,
-- and every policy is dropped before it is created.
-- ============================================================

begin;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'coach-meals',
  'coach-meals',
  false,
  8388608, -- 8 MB, the same limit the client's meal photos use
  array['image/jpeg', 'image/png', 'image/webp']
)
on conflict (id) do update
  set public             = excluded.public,
      file_size_limit    = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

-- The first path segment is the coach's user id, so a coach can only touch his
-- own folder even if a client sends him a path from somewhere else.
drop policy if exists coach_meals_photo_insert on storage.objects;
create policy coach_meals_photo_insert on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'coach-meals'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists coach_meals_photo_update on storage.objects;
create policy coach_meals_photo_update on storage.objects
  for update to authenticated
  using (
    bucket_id = 'coach-meals'
    and (storage.foldername(name))[1] = auth.uid()::text
  )
  with check (
    bucket_id = 'coach-meals'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists coach_meals_photo_delete on storage.objects;
create policy coach_meals_photo_delete on storage.objects
  for delete to authenticated
  using (
    bucket_id = 'coach-meals'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists coach_meals_photo_read on storage.objects;
create policy coach_meals_photo_read on storage.objects
  for select to authenticated
  using (
    bucket_id = 'coach-meals'
    and (
      (storage.foldername(name))[1] = auth.uid()::text
      or exists (
        select 1 from public.subscriptions s
         where s.client_id = auth.uid()
           and s.coach_id::text = (storage.foldername(name))[1]
           and s.status = 'active'
      )
    )
  );

commit;
