-- The app reaches a client's programme through the assignment he was sent
-- (workout_assignments.program_id), but the api schema never modelled that link,
-- so the plan screen had no way to find its programme over the API. Add it here,
-- nullable: existing assignments simply carry no programme.
alter table api.workout_assignments
  add column if not exists program_id uuid references api.training_programs(id) on delete set null;
