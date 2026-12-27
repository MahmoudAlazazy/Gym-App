-- Errors, kept where they can be read back.
--
-- The server wrote its faults to stdout and lost them: a user says "it broke",
-- the response carries a request id, and nothing on the server ties that id to
-- the stack that produced it. This is that record. It is deliberately plain - a
-- table an admin endpoint can page through today, and the same table any
-- external service could be fed from later.
--
-- Retention is enforced in code (rows older than ERROR_RETENTION_DAYS, 30 by
-- default, are deleted on a timer), so the table cannot grow without bound.

create table if not exists api.error_log (
  id          uuid primary key default gen_random_uuid(),
  message     text not null,
  stack       text,
  method      text,
  route       text,
  status      int,
  request_id  text,
  user_id     uuid,
  source      text not null default 'request',
  created_at  timestamptz not null default now()
);

create index if not exists error_log_created_idx on api.error_log (created_at desc);
create index if not exists error_log_request_idx on api.error_log (request_id);
