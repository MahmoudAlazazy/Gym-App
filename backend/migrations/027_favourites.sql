-- The exercises he saved.
--
-- One row per person per exercise, with the pair as the key, so a second tap
-- cannot make a second favourite. Deleting the account takes them with it; a
-- catalogue exercise that goes away takes its rows too.

create table if not exists api.favourites (
  user_id     uuid not null references api.users(id) on delete cascade,
  exercise_id text not null references api.exercise_catalogue(id) on delete cascade,
  created_at  timestamptz not null default now(),
  primary key (user_id, exercise_id)
);

create index if not exists favourites_user_idx
  on api.favourites (user_id, created_at desc);
