-- Work that outlives the request.
--
-- Every notification's push, every announcement and every retry used to happen
-- inside the request that caused it: a slow or failing Firebase call held the
-- caller open, and a failure was lost with the response. This is the outbox the
-- request writes to and a worker drains, so the request answers as soon as the
-- row is stored and the delivery gets its own attempts.
--
-- Additive only: nothing existing reads or writes this table yet.

create table if not exists api.jobs (
  id          uuid primary key default gen_random_uuid(),
  kind        text not null,
  payload     jsonb not null,
  run_after   timestamptz not null default now(),
  attempts    int not null default 0,
  locked_at   timestamptz,
  done_at     timestamptz,
  last_error  text,
  created_at  timestamptz not null default now()
);

create index if not exists jobs_due_idx on api.jobs (run_after) where done_at is null;
