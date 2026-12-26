-- Google sign-in accounts have no password; the email path still sets one.
alter table api.users alter column password_hash drop not null;

-- Default commission, matching the rate the admin dashboard already uses (10%).
insert into api.settings (key, value)
values ('commission', '{"coach_subscription_percent": 10.00, "client_payment_percent": 10.00}'::jsonb)
on conflict (key) do nothing;

-- Bring the exercise catalogue over from the Supabase table the apps use today.
--
-- That table lives in the old database, not in this repo: on a fresh database
-- the statement below used to fail with "relation public.exercise_catalogue does
-- not exist", which stopped the whole migration run at 002 and made the schema
-- impossible to rebuild anywhere but the one server it was written against.
-- Guarded, it copies when the source is there (every existing deployment) and
-- skips when it is not (a new database, a test database, a restore).
do $$
begin
  if to_regclass('public.exercise_catalogue') is not null then
    insert into api.exercise_catalogue
      (id, name, body_part, equipment, target_muscle, secondary_muscles, category, difficulty,
       description, instructions, media_path, is_hold, is_assisted, track_by, needs_kit,
       source, source_license, source_attribution)
    select id, name, body_part, equipment, target_muscle, secondary_muscles, category, difficulty,
           description, instructions, media_path, is_hold, is_assisted, track_by, needs_kit,
           source, source_license, source_attribution
      from public.exercise_catalogue
    on conflict (id) do nothing;
  end if;
end $$;
