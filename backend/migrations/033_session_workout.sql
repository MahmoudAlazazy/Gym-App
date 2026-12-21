-- A booked session can say which workout it will run.
--
-- The coach books an appointment with a client and picks the session template
-- the client will train that day. Without the link the appointment carried only
-- a title, so the client's app could not show what he was going to do, and the
-- template's "times this week" could not count the appointments that use it.
--
-- on delete set null: retiring a template must not delete the coach's calendar
-- or a session a client already attended.

alter table api.sessions
  add column if not exists workout_id uuid references api.workouts (id) on delete set null;

create index if not exists sessions_workout_idx on api.sessions (workout_id);
