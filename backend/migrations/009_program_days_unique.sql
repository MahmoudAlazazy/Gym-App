-- One programme day is one row.
--
-- The editor saves the whole grid at once, so the grid has to be keyed by
-- (programme, week, weekday): without this, saving twice leaves two sessions on
-- the same day and the client's calendar shows both. Rows written before the
-- key existed are collapsed onto the newest one first.
delete from api.program_days a
 using api.program_days b
 where a.program_id = b.program_id
   and a.week_index = b.week_index
   and a.day_of_week = b.day_of_week
   and (a.created_at, a.id) < (b.created_at, b.id);

create unique index if not exists program_days_program_week_day_key
  on api.program_days (program_id, week_index, day_of_week);
