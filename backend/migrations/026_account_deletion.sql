-- A deleted account keeps its row.
--
-- The email and the phone stay bound to the deleted account, so the same address
-- cannot quietly become a fresh account, and the history that points at this id
-- (workouts, meals, payments, audit) keeps pointing at something real. Reads and
-- sign-in filter on deleted_at, so the account is gone from every list and every
-- session the moment it is set.

alter table api.users
  add column if not exists deleted_at timestamptz;

create index if not exists users_deleted_at_idx
  on api.users (deleted_at)
  where deleted_at is not null;
