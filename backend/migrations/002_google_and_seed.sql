-- Google sign-in accounts have no password; the email path still sets one.
alter table api.users alter column password_hash drop not null;

-- Default commission, matching the rate the admin dashboard already uses (10%).
insert into api.settings (key, value)
values ('commission', '{"coach_subscription_percent": 10.00, "client_payment_percent": 10.00}'::jsonb)
on conflict (key) do nothing;

-- Bring the exercise catalogue over from the Supabase table the apps use today.
insert into api.exercise_catalogue
  (id, name, body_part, equipment, target_muscle, secondary_muscles, category, difficulty,
   description, instructions, media_path, is_hold, is_assisted, track_by, needs_kit,
   source, source_license, source_attribution)
select id, name, body_part, equipment, target_muscle, secondary_muscles, category, difficulty,
       description, instructions, media_path, is_hold, is_assisted, track_by, needs_kit,
       source, source_license, source_attribution
  from public.exercise_catalogue
on conflict (id) do nothing;
