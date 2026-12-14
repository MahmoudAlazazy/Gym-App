-- Security hardening: session revocation, account lockout.
--
-- token_version   Bumped when every session for an account must end (password
--                 change, password reset, refresh-token reuse). The access token
--                 carries the version it was minted with and is refused once the
--                 two disagree, so revocation no longer waits for the 15-minute
--                 token lifetime to run out.
-- failed_login_count / locked_until
--                 Per-account brute-force lockout. Lives in the database, so it
--                 survives a restart and holds across instances, unlike the
--                 in-process rate limiter.

alter table api.users
  add column if not exists token_version int not null default 0,
  add column if not exists failed_login_count int not null default 0,
  add column if not exists locked_until timestamptz;

create index if not exists users_locked_until_idx
  on api.users (locked_until)
  where locked_until is not null;

-- Password resets are guesses against a six-digit code; the attempt count has
-- to be readable per row, and an old reset must not stay usable forever.
create index if not exists password_resets_open_idx
  on api.password_resets (user_id, created_at desc)
  where consumed_at is null;

-- Idempotency lookups are scoped by account now, so the key alone is not the
-- whole identity of a stored response.
create index if not exists idempotency_user_idx
  on api.idempotency (user_id, route, created_at desc);
