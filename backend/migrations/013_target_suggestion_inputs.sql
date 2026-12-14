-- A suggested target keeps the inputs it was worked out from.
--
-- The coach is asked to approve numbers, and he can only judge them if he sees
-- what they came from: weight, goal, days per week, height, age, and whether the
-- weight was a fallback because the client had none. Those live here rather than
-- in six nullable columns, because nothing else reads them and they belong to
-- the suggestion, not to the target the coach ends up approving.
alter table api.nutrition_targets
  add column if not exists inputs jsonb;

comment on column api.nutrition_targets.inputs is 'The inputs a suggested target was calculated from. Null on a target the coach set himself.';
