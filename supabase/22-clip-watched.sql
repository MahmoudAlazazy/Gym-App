-- ============================================================
-- 22 - The coach's side of form check
-- Run after schema.sql and 19-form-check-clips.sql.
--
-- 19 created the clips bucket. This adds the one thing the coach's list needs to
-- answer "what have I not looked at yet": a watched timestamp, and the right for
-- the coach on the row to set it.
--
-- Idempotent: the column is added only if missing, the policy is dropped and
-- recreated by name, and the file refuses with a named STOP rather than
-- half-applying.
-- ============================================================

begin;

-- ------------------------------------------------------------
-- 0. Preconditions
-- ------------------------------------------------------------
do $$
begin
  if not exists (select 1 from information_schema.tables
                  where table_schema = 'public' and table_name = 'workout_clips') then
    raise exception 'STOP: public.workout_clips is missing. Run schema.sql first.';
  end if;
  if not exists (select 1 from storage.buckets where id = 'clips') then
    raise exception 'STOP: the clips bucket is missing. Run 19-form-check-clips.sql first.';
  end if;
end $$;

-- ------------------------------------------------------------
-- 1. When the coach opened it
-- ------------------------------------------------------------
alter table public.workout_clips
  add column if not exists watched_at timestamptz;

comment on column public.workout_clips.watched_at is
  'Set the first time the coach opens the clip. Null means he has not looked yet.';

create index if not exists workout_clips_unwatched_idx
  on public.workout_clips (coach_id, recorded_at desc)
  where watched_at is null;

-- ------------------------------------------------------------
-- 2. The coach may mark his own clips watched, and nothing else
--    A column-level grant keeps him from editing the client's clip: he can only
--    write watched_at.
-- ------------------------------------------------------------
grant update (watched_at) on public.workout_clips to authenticated;

drop policy if exists workout_clips_coach_watched on public.workout_clips;
create policy workout_clips_coach_watched on public.workout_clips
  for update to authenticated
  using (coach_id = auth.uid())
  with check (coach_id = auth.uid());

-- ------------------------------------------------------------
-- 3. Self-check
-- ------------------------------------------------------------
do $$
declare
  v_missing text;
begin
  select string_agg(x, ', ') into v_missing
    from (
      select 'workout_clips.watched_at' as x
       where not exists (select 1 from information_schema.columns
                          where table_schema = 'public' and table_name = 'workout_clips'
                            and column_name = 'watched_at')
      union all
      select 'workout_clips_coach_watched policy'
       where not exists (select 1 from pg_policies
                          where schemaname = 'public' and tablename = 'workout_clips'
                            and policyname = 'workout_clips_coach_watched')
      union all
      select 'watched_at grant'
       where not exists (select 1 from information_schema.column_privileges
                          where table_schema = 'public' and table_name = 'workout_clips'
                            and column_name = 'watched_at' and privilege_type = 'UPDATE')
    ) q;

  if v_missing is not null then
    raise exception 'STOP: this file did not finish: %', v_missing;
  end if;
end $$;

commit;
