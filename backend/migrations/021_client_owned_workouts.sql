-- A client with no coach builds and owns his own workouts.
--
-- Until now a workout could only exist under a coach: api.workouts.coach_id and
-- api.workout_assignments.coach_id were both NOT NULL and both pointed at
-- api.coaches. A client training on his own had nowhere to put a plan, and the
-- client builder endpoint wrote his own user id into coach_id, which is not a
-- coach row and fails the foreign key.
--
-- created_by is the user who owns the workout, whoever made it: the coach's id
-- for a coach-built plan, the client's id for one he built himself. coach_id
-- stays as the link to a coach and is null on a self-made plan, so every query
-- that asks "my coach's workouts" keeps working unchanged.

alter table api.workouts alter column coach_id drop not null;
alter table api.workouts add column if not exists created_by uuid references api.users(id) on delete cascade;

-- Every workout that exists today was made by its coach.
update api.workouts set created_by = coach_id where created_by is null;

create index if not exists workouts_created_by_idx on api.workouts(created_by);

-- The assignment of a self-made plan has no coach on it either. client_id is
-- what identifies whose session it is.
alter table api.workout_assignments alter column coach_id drop not null;

-- Deleting a workout he made himself archives it instead of dropping the rows:
-- the assignments and the logged sets behind it are his history, and a plan he
-- trained should not take that with it.
alter table api.workouts add column if not exists archived_at timestamptz;
