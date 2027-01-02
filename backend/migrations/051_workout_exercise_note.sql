-- A note on one exercise in a routine.
--
-- His routine card has a ملاحظة control beside الراحة: a line the client writes
-- about that movement ("الكوع بيوجعني، خفف الوزن"). There was nowhere to keep it,
-- so it would have been dropped on save. One column, on the row it describes.
alter table api.workout_exercises
  add column if not exists note text;
