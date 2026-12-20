-- One AI analysis per form-check clip, and the coach's review of it.
--
-- The report is the machine's record: what the rules measured on the coach's
-- own phone. The review is the coach's: what he kept, what he dropped, what he
-- rewrote. They are two columns and not one row of prose because only the
-- second one may ever reach the client, and a query that sends feedback should
-- not be able to pick up the first by mistake.
--
-- Nothing here is public. The coach reaches a row only through a clip that is
-- already his, and the clip's client never reads this table.

create table if not exists api.form_check_analyses (
  form_check_id uuid primary key references api.form_checks(id) on delete cascade,
  coach_id uuid not null references api.users(id) on delete cascade,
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

alter table api.form_check_analyses enable row level security;

-- The API talks to this schema with the service role, which bypasses RLS; these
-- policies exist so a leaked anon key cannot read analyses either.
drop policy if exists form_check_analyses_coach_read on api.form_check_analyses;
create policy form_check_analyses_coach_read on api.form_check_analyses
  for select using (coach_id = auth.uid());

drop policy if exists form_check_analyses_coach_write on api.form_check_analyses;
create policy form_check_analyses_coach_write on api.form_check_analyses
  for all using (coach_id = auth.uid()) with check (coach_id = auth.uid());
