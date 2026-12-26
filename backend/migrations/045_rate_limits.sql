-- Limits that every instance agrees on.
--
-- The limiter lived in a Map inside one process: two instances meant two
-- independent allowances, a restart forgot everything, and an attacker who
-- spread a login attempt across instances got the sum of both. This table is
-- the shared counter: one row per key, incremented atomically, with the window
-- written on the row so an expired window starts again on its own.
--
-- Additive only. Nothing reads it until the code below asks for it, and a
-- missing row is the first hit of a window.

create table if not exists api.rate_limits (
  key       text primary key,
  count     integer not null,
  reset_at  timestamptz not null
);

-- The sweep deletes by age; this is the index it reads.
create index if not exists rate_limits_reset_idx on api.rate_limits (reset_at);
