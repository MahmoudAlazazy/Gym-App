-- One row per set.
--
-- The app logs a set the moment it is ticked, and a retry after a dropped
-- connection used to insert the same set a second time. The log is what the
-- coach reads and what the home screen counts, so a duplicate is a wrong number
-- in someone's training history. A set is now identified by (assignment,
-- exercise, set_number): a repeat write updates that row instead of adding one.
--
-- Existing duplicates are removed first, keeping the newest row of each set,
-- because the unique index cannot be created while they are there.

with ranked as (
  select id,
         row_number() over (
           partition by assignment_id, exercise_id, set_number
           order by completed_at desc, id desc
         ) as rn
    from api.workout_logs
   where exercise_id is not null
)
delete from api.workout_logs l
 using ranked r
 where l.id = r.id
   and r.rn > 1;

create unique index if not exists workout_logs_set_once
  on api.workout_logs (assignment_id, exercise_id, set_number);
