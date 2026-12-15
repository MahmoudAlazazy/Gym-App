-- The coach prescribes the load, not only the exercise.
--
-- A session line reads "bench press, 4 sets, 10 reps, 40 kg". Sets and reps were
-- already on the row; the weight the client should put on the bar was not, so the
-- coach could not say it and the client had nothing in front of him when he
-- logged his own. The client's logged weight stays in api.workout_logs: this
-- column is the prescription, his row is the record of what he actually did.
alter table api.workout_exercises add column if not exists target_weight_kg numeric(6,1)
  check (target_weight_kg is null or (target_weight_kg >= 0 and target_weight_kg <= 1000));
