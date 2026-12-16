-- Water, one row per client per day.
--
-- The day is the client's own calendar day: every read and write resolves it
-- with (now() at time zone 'Africa/Cairo')::date, so the count turns over at his
-- midnight rather than at UTC's, and a cup drunk at 1am belongs to that day.
-- The row is keyed on (client, day) so a tap is an upsert and never a second
-- row for the same day.

create table if not exists api.water_log (
  client_id uuid not null references api.users(id) on delete cascade,
  day date not null,
  cups smallint not null default 0 check (cups between 0 and 40),
  updated_at timestamptz not null default now(),
  primary key (client_id, day)
);

comment on table api.water_log is 'Cups of water a client drank on a day, on the Africa/Cairo calendar.';
