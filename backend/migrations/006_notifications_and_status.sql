-- Notifications and push tokens: both apps show a notifications screen and
-- register device tokens.
create table if not exists api.notifications (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null references api.users(id) on delete cascade,
  kind       text not null,
  title      text not null,
  body       text,
  data       jsonb,
  read_at    timestamptz,
  created_at timestamptz not null default now()
);
create index if not exists notifications_user_idx on api.notifications(user_id, created_at desc);

create table if not exists api.push_tokens (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null references api.users(id) on delete cascade,
  token      text not null,
  platform   text not null check (platform in ('ios','android','web')),
  updated_at timestamptz not null default now(),
  unique (user_id, token)
);

-- Per-exercise completion inside one assignment.
create table if not exists api.workout_exercise_status (
  id                  uuid primary key default gen_random_uuid(),
  assignment_id       uuid not null references api.workout_assignments(id) on delete cascade,
  workout_exercise_id uuid not null references api.workout_exercises(id) on delete cascade,
  client_id           uuid not null references api.users(id) on delete cascade,
  status              text not null default 'pending' check (status in ('pending','done','skipped')),
  updated_at          timestamptz not null default now(),
  unique (assignment_id, workout_exercise_id)
);

-- Food search for the meal screens (name or barcode).
create table if not exists api.foods (
  id         uuid primary key default gen_random_uuid(),
  name       text not null,
  name_ar    text,
  barcode    text unique,
  kcal       numeric(7,1),
  protein_g  numeric(6,1),
  carbs_g    numeric(6,1),
  fat_g      numeric(6,1),
  source     text not null default 'manual',
  created_at timestamptz not null default now()
);
create index if not exists foods_name_idx on api.foods (lower(name));

-- The questionnaire screens also collect injuries, where he trains and his
-- experience level; keep them instead of dropping what the form sends.
alter table api.goal_profiles
  add column if not exists injuries text[] not null default '{}',
  add column if not exists place text,
  add column if not exists experience_level text;
