-- A form-check clip carries how long it runs, and whether the coach has opened it.
--
-- The app shows both: the duration under the clip, and a mark for the coach's
-- own list so he can tell a clip he has watched from one he has not. The table
-- only had the reply, which is a different fact: a coach can watch a clip and
-- answer it later.
alter table api.form_checks
  add column if not exists duration_seconds integer,
  add column if not exists watched_at timestamptz;

comment on column api.form_checks.duration_seconds is 'How long the clip runs, when it could be read from the file. Null means unknown, not zero.';
comment on column api.form_checks.watched_at is 'When the coach first opened the clip. Null means he has not looked yet.';
