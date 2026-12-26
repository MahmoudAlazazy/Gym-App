-- What 037 would remove, before it removes it. Read-only.
with ranked as (
  select id, assignment_id, set_number, completed_at, reps, weight_kg,
         row_number() over (partition by assignment_id, set_number
                            order by completed_at desc, id desc) as rn
    from api.workout_logs
   where exercise_id is null
)
select id, assignment_id, set_number, completed_at, reps, weight_kg, rn
  from ranked
 where rn > 1
 order by assignment_id, set_number, rn;
