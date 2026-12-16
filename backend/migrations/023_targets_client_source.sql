-- A client can accept his own numbers from the targets screen. Until now the
-- only way a target became approved was a coach doing it, and the source column
-- says which of the two happened, so the coach can still see the difference.
alter table api.nutrition_targets drop constraint nutrition_targets_source_check;
alter table api.nutrition_targets
  add constraint nutrition_targets_source_check
  check (source in ('suggested', 'coach', 'client'));
