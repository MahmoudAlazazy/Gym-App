-- ============================================================
-- 19 - The clips bucket for form checks
-- Run after supabase/schema.sql (and 18). Safe to re-run.
--
-- workout_clips already exists in schema.sql, but there was no bucket for the
-- file itself, so the app had nowhere to upload a clip. This adds the private
-- 'clips' bucket and the three policies that go with it: a client uploads into
-- his own folder, a client reads his own, a coach reads the clips addressed to
-- him through the workout_clips row.
-- ============================================================

begin;

do $$
begin
  if not exists (select 1 from information_schema.tables
                  where table_schema = 'public' and table_name = 'workout_clips') then
    raise exception 'STOP: public.workout_clips is missing. Run schema.sql first.';
  end if;
end $$;

insert into storage.buckets (id, name, public)
values ('clips', 'clips', false)
on conflict (id) do nothing;

drop policy if exists clips_insert_own on storage.objects;
create policy clips_insert_own on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'clips'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists clips_select_party on storage.objects;
create policy clips_select_party on storage.objects
  for select to authenticated
  using (
    bucket_id = 'clips'
    and (
      (storage.foldername(name))[1] = auth.uid()::text
      or exists (
        select 1 from public.workout_clips c
         where c.storage_path = storage.objects.name
           and c.coach_id = auth.uid()
      )
    )
  );

drop policy if exists clips_delete_own on storage.objects;
create policy clips_delete_own on storage.objects
  for delete to authenticated
  using (
    bucket_id = 'clips'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

do $$
begin
  if not exists (select 1 from storage.buckets where id = 'clips') then
    raise exception 'STOP: the clips bucket was not created';
  end if;
end $$;

commit;
