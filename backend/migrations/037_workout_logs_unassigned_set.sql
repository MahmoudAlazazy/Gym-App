-- One set, one row, even when the exercise is not named.
--
-- The unique index on (assignment_id, exercise_id, set_number) cannot see a row
-- whose exercise is null, because a null never equals a null. The app logs a set
-- the moment it is ticked, and when it does not send an exercise id a retry
-- after a dropped connection writes the same set again. That is not theory: the
-- live database holds 71 rows without an exercise id, and 46 of them are repeats
-- across 22 sets.
--
-- The preview below shows exactly the rows this deletes. It keeps the newest row
-- of each (assignment, set) and removes the rest, which is what the live audit
-- counted: 46 rows, and 46 rows is the number the owner was shown before this
-- was written.
--
--   with ranked as (
--     select id, assignment_id, set_number, completed_at, reps, weight_kg,
--            row_number() over (partition by assignment_id, set_number
--                               order by completed_at desc, id desc) as rn
--       from api.workout_logs where exercise_id is null
--   )
--   select * from ranked where rn > 1 order by assignment_id, set_number, rn;
--
-- Nothing here touches a row that names its exercise: those are already covered
-- by workout_logs_set_once and the audit found no duplicates among them.

with ranked as (
  select id,
         row_number() over (
           partition by assignment_id, set_number
           order by completed_at desc, id desc
         ) as rn
    from api.workout_logs
   where exercise_id is null
)
delete from api.workout_logs l
 using ranked r
 where l.id = r.id
   and r.rn > 1;

create unique index if not exists workout_logs_set_once_unassigned
  on api.workout_logs (assignment_id, set_number)
  where exercise_id is null;
