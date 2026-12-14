-- ============================================================
-- 31 - workout_clips.watched_at, the column the form-check screen writes
--
-- The client app reads and updates watched_at on workout_clips (form_check_
-- supabase_gateway.dart selects it and sets it when the client opens a clip),
-- and the table never had the column, so the read failed with 42703 before any
-- policy ran. Nothing else in the audit was missing a column: every other name
-- the apps ask for exists, or belongs to a joined table inside the select.
--
-- Additive only: no drop, no rewrite, no backfill.
-- ============================================================

alter table public.workout_clips
  add column if not exists watched_at timestamp with time zone;

-- The coach sees which clips his client has opened; the client sets his own.
comment on column public.workout_clips.watched_at is
  'When the client first opened the clip. Null until then.';
