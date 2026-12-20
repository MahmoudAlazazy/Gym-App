-- The machine's analysis of one form-check clip, and the coach's review of it.
--
-- One row per clip: a re-run is a new reading of the same clip, not a second
-- analysis to choose between, so the clip's id is the key and a second write
-- replaces the row.
--
-- report and review are two columns and not one: only the review is the coach's
-- own words, and only it may ever reach the client, so the query that sends
-- feedback cannot pick up the machine's record by mistake.
--
-- No row level security here. The API's own role does not bypass RLS, and the
-- policies a Supabase session would need are written against auth.uid(), which a
-- direct connection does not carry; enabling it would lock the API out of its
-- own table. A coach reaches a row only through a clip that is already his, and
-- every route checks that before it reads or writes.

create table if not exists api.form_check_analyses (
  form_check_id uuid primary key references api.form_checks (id) on delete cascade,
  coach_id uuid not null references api.users (id) on delete cascade,
  exercise_id text not null,
  status text not null default 'completed',
  model_version text,
  analysis_version integer not null default 1,
  report jsonb not null,
  review jsonb,
  created_at timestamptz not null default now(),
  reviewed_at timestamptz
);

create index if not exists form_check_analyses_coach_idx
  on api.form_check_analyses (coach_id, created_at desc);
