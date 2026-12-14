-- FIT CLUB backend schema. Everything lives in the `api` schema so it never
-- collides with the Supabase tables the Flutter apps use today.

create table if not exists api.users (
  id                uuid primary key default gen_random_uuid(),
  email             text not null,
  password_hash     text not null,
  role              text not null default 'client' check (role in ('client','coach','admin')),
  full_name         text,
  phone             text,
  avatar_url        text,
  email_verified_at timestamptz,
  status            text not null default 'active' check (status in ('active','suspended')),
  created_at        timestamptz not null default now(),
  updated_at        timestamptz not null default now()
);
create unique index if not exists users_email_uidx on api.users (lower(email));

create table if not exists api.pending_registrations (
  id            uuid primary key default gen_random_uuid(),
  email         text not null,
  password_hash text not null,
  full_name     text,
  role          text not null default 'client' check (role in ('client','coach')),
  phone         text,
  code_hash     text not null,
  token_hash    text not null,
  attempts      int  not null default 0,
  expires_at    timestamptz not null,
  last_sent_at  timestamptz not null default now(),
  created_at    timestamptz not null default now()
);
create unique index if not exists pending_registrations_email_uidx on api.pending_registrations (lower(email));

create table if not exists api.refresh_tokens (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null references api.users(id) on delete cascade,
  token_hash text not null unique,
  expires_at timestamptz not null,
  revoked_at timestamptz,
  user_agent text,
  created_at timestamptz not null default now()
);
create index if not exists refresh_tokens_user_idx on api.refresh_tokens(user_id);

create table if not exists api.password_resets (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null references api.users(id) on delete cascade,
  code_hash   text not null,
  token_hash  text not null,
  attempts    int not null default 0,
  expires_at  timestamptz not null,
  consumed_at timestamptz,
  created_at  timestamptz not null default now()
);
create index if not exists password_resets_user_idx on api.password_resets(user_id);

create table if not exists api.settings (
  key        text primary key,
  value      jsonb not null,
  updated_at timestamptz not null default now(),
  updated_by uuid references api.users(id) on delete set null
);

create table if not exists api.coaches (
  user_id            uuid primary key references api.users(id) on delete cascade,
  headline           text,
  bio                text,
  specialty          text,
  city               text,
  years_experience   int check (years_experience >= 0),
  rating             numeric(2,1) not null default 5.0 check (rating >= 0 and rating <= 5),
  reviews_count      int not null default 0,
  clients_count      int not null default 0,
  cover_url          text,
  is_listed          boolean not null default true,
  approval_status    text not null default 'pending' check (approval_status in ('pending','approved','rejected')),
  approved_at        timestamptz,
  approved_by        uuid references api.users(id) on delete set null,
  rejection_reason   text,
  commission_percent numeric(5,2) check (commission_percent >= 0 and commission_percent <= 100),
  created_at         timestamptz not null default now(),
  updated_at         timestamptz not null default now()
);

create table if not exists api.coach_applications (
  id          uuid primary key default gen_random_uuid(),
  coach_id    uuid not null references api.coaches(user_id) on delete cascade,
  specialty   text,
  experience  text,
  message     text,
  receipt_url text,
  status      text not null default 'pending' check (status in ('pending','approved','rejected')),
  reviewed_by uuid references api.users(id) on delete set null,
  reviewed_at timestamptz,
  review_note text,
  created_at  timestamptz not null default now()
);
create index if not exists coach_applications_status_idx on api.coach_applications(status);

create table if not exists api.plans (
  id                 uuid primary key default gen_random_uuid(),
  coach_id           uuid not null references api.coaches(user_id) on delete cascade,
  name               text not null,
  description        text,
  price_cents        int  not null check (price_cents >= 0),
  currency           text not null default 'EGP',
  interval_months    int  not null default 1 check (interval_months in (1,3,6,12)),
  sessions_per_month int,
  features           text[] not null default '{}',
  is_active          boolean not null default true,
  sort_order         int not null default 0,
  created_at         timestamptz not null default now(),
  updated_at         timestamptz not null default now()
);
create index if not exists plans_coach_idx on api.plans(coach_id);

create table if not exists api.subscriptions (
  id                 uuid primary key default gen_random_uuid(),
  client_id          uuid not null references api.users(id) on delete cascade,
  coach_id           uuid not null references api.coaches(user_id) on delete cascade,
  plan_id            uuid not null references api.plans(id) on delete restrict,
  status             text not null default 'pending'
                     check (status in ('pending','active','past_due','canceled','expired','rejected')),
  started_at         timestamptz,
  current_period_end timestamptz,
  canceled_at        timestamptz,
  receipt_url        text,
  reviewed_by        uuid references api.users(id) on delete set null,
  reviewed_at        timestamptz,
  review_note        text,
  created_at         timestamptz not null default now(),
  updated_at         timestamptz not null default now()
);
create index if not exists subscriptions_client_idx on api.subscriptions(client_id);
create index if not exists subscriptions_coach_idx on api.subscriptions(coach_id);

create table if not exists api.payments (
  id              uuid primary key default gen_random_uuid(),
  subscription_id uuid references api.subscriptions(id) on delete set null,
  client_id       uuid references api.users(id) on delete set null,
  coach_id        uuid references api.coaches(user_id) on delete set null,
  amount_cents    int not null check (amount_cents >= 0),
  currency        text not null default 'EGP',
  status          text not null default 'pending' check (status in ('pending','paid','failed','refunded')),
  method          text,
  reference       text,
  raw             jsonb,
  created_at      timestamptz not null default now()
);
create index if not exists payments_coach_idx on api.payments(coach_id);

create table if not exists api.workouts (
  id               uuid primary key default gen_random_uuid(),
  coach_id         uuid not null references api.coaches(user_id) on delete cascade,
  title            text not null,
  description      text,
  level            text not null default 'intermediate' check (level in ('beginner','intermediate','advanced')),
  duration_minutes int check (duration_minutes > 0),
  cover_url        text,
  is_template      boolean not null default true,
  created_at       timestamptz not null default now(),
  updated_at       timestamptz not null default now()
);
create index if not exists workouts_coach_idx on api.workouts(coach_id);

create table if not exists api.workout_exercises (
  id             uuid primary key default gen_random_uuid(),
  workout_id     uuid not null references api.workouts(id) on delete cascade,
  catalogue_id   text,
  name           text not null,
  sets           int  not null default 3 check (sets > 0),
  reps           text not null default '10',
  rest_seconds   int  not null default 60 check (rest_seconds >= 0),
  target_muscle  text,
  video_url      text,
  notes          text,
  position_index int not null default 0,
  created_at     timestamptz not null default now()
);
create index if not exists workout_exercises_workout_idx on api.workout_exercises(workout_id);

create table if not exists api.workout_assignments (
  id            uuid primary key default gen_random_uuid(),
  workout_id    uuid not null references api.workouts(id) on delete cascade,
  client_id     uuid not null references api.users(id) on delete cascade,
  coach_id      uuid not null references api.coaches(user_id) on delete cascade,
  scheduled_for date not null default current_date,
  status        text not null default 'scheduled' check (status in ('scheduled','in_progress','done','skipped')),
  started_at    timestamptz,
  completed_at  timestamptz,
  created_at    timestamptz not null default now()
);
create index if not exists assignments_client_idx on api.workout_assignments(client_id);
create index if not exists assignments_coach_idx on api.workout_assignments(coach_id);

create table if not exists api.workout_logs (
  id            uuid primary key default gen_random_uuid(),
  assignment_id uuid not null references api.workout_assignments(id) on delete cascade,
  exercise_id   uuid references api.workout_exercises(id) on delete set null,
  client_id     uuid not null references api.users(id) on delete cascade,
  set_number    int  not null check (set_number > 0),
  reps          int  check (reps >= 0),
  weight_kg     numeric(6,2) check (weight_kg >= 0),
  rpe           int  check (rpe between 1 and 10),
  completed_at  timestamptz not null default now()
);
create index if not exists workout_logs_assignment_idx on api.workout_logs(assignment_id);

create table if not exists api.training_programs (
  id         uuid primary key default gen_random_uuid(),
  coach_id   uuid not null references api.coaches(user_id) on delete cascade,
  client_id  uuid references api.users(id) on delete cascade,
  title      text not null,
  goal       text,
  weeks      int  not null default 4 check (weeks between 1 and 52),
  notes      text,
  is_active  boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists programs_coach_idx on api.training_programs(coach_id);
create index if not exists programs_client_idx on api.training_programs(client_id);

create table if not exists api.program_days (
  id          uuid primary key default gen_random_uuid(),
  program_id  uuid not null references api.training_programs(id) on delete cascade,
  week_index  int  not null default 1 check (week_index > 0),
  day_of_week int  not null check (day_of_week between 1 and 7),
  workout_id  uuid references api.workouts(id) on delete set null,
  label       text,
  created_at  timestamptz not null default now()
);
create index if not exists program_days_program_idx on api.program_days(program_id);

create table if not exists api.sessions (
  id         uuid primary key default gen_random_uuid(),
  client_id  uuid not null references api.users(id) on delete cascade,
  coach_id   uuid not null references api.coaches(user_id) on delete cascade,
  title      text,
  starts_at  timestamptz not null,
  ends_at    timestamptz not null,
  location   text,
  status     text not null default 'scheduled' check (status in ('scheduled','completed','canceled','no_show')),
  notes      text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists sessions_client_idx on api.sessions(client_id);
create index if not exists sessions_coach_idx on api.sessions(coach_id);

create table if not exists api.meals (
  id          uuid primary key default gen_random_uuid(),
  coach_id    uuid not null references api.coaches(user_id) on delete cascade,
  name        text not null,
  name_ar     text,
  kcal        numeric(7,1),
  protein_g   numeric(6,1),
  carbs_g     numeric(6,1),
  fat_g       numeric(6,1),
  photo_url   text,
  category    text,
  is_public   boolean not null default false,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);
create index if not exists meals_coach_idx on api.meals(coach_id);

create table if not exists api.meal_entries (
  id          uuid primary key default gen_random_uuid(),
  client_id   uuid not null references api.users(id) on delete cascade,
  coach_id    uuid references api.coaches(user_id) on delete set null,
  eaten_on    date not null default current_date,
  meal_slot   text not null default 'lunch' check (meal_slot in ('breakfast','lunch','dinner','snack')),
  name        text not null,
  meal_id     uuid references api.meals(id) on delete set null,
  grams       numeric(7,1),
  energy_kcal numeric(7,1),
  protein_g   numeric(6,1),
  carb_g      numeric(6,1),
  fat_g       numeric(6,1),
  photo_url   text,
  note        text,
  created_at  timestamptz not null default now()
);
create index if not exists meal_entries_client_idx on api.meal_entries(client_id, eaten_on);

create table if not exists api.nutrition_targets (
  id             uuid primary key default gen_random_uuid(),
  client_id      uuid not null references api.users(id) on delete cascade,
  coach_id       uuid references api.coaches(user_id) on delete set null,
  effective_from date not null default current_date,
  energy_kcal    numeric(7,1),
  protein_g      numeric(6,1),
  carb_g         numeric(6,1),
  fat_g          numeric(6,1),
  fibre_g        numeric(6,1),
  source         text not null default 'coach' check (source in ('suggested','coach')),
  approved_at    timestamptz,
  approved_by    uuid references api.users(id) on delete set null,
  created_at     timestamptz not null default now()
);
create index if not exists nutrition_targets_client_idx on api.nutrition_targets(client_id, effective_from desc);

create table if not exists api.goal_profiles (
  id            uuid primary key default gen_random_uuid(),
  client_id     uuid not null references api.users(id) on delete cascade,
  goal          text,
  weight_kg     numeric(5,1),
  height_cm     numeric(5,1),
  age           int,
  days_per_week int,
  activity      text,
  notes         text,
  created_at    timestamptz not null default now()
);
create index if not exists goal_profiles_client_idx on api.goal_profiles(client_id, created_at desc);

create table if not exists api.chat_messages (
  id          uuid primary key default gen_random_uuid(),
  client_id   uuid not null references api.users(id) on delete cascade,
  coach_id    uuid not null references api.coaches(user_id) on delete cascade,
  sender_id   uuid not null references api.users(id) on delete cascade,
  body        text,
  attachment_url text,
  attachment_type text check (attachment_type in ('image','video')),
  read_at     timestamptz,
  created_at  timestamptz not null default now()
);
create index if not exists chat_messages_pair_idx on api.chat_messages(client_id, coach_id, created_at);

create table if not exists api.form_checks (
  id          uuid primary key default gen_random_uuid(),
  client_id   uuid not null references api.users(id) on delete cascade,
  coach_id    uuid references api.coaches(user_id) on delete set null,
  exercise    text,
  video_url   text not null,
  note        text,
  status      text not null default 'pending' check (status in ('pending','reviewed')),
  reply       text,
  replied_at  timestamptz,
  created_at  timestamptz not null default now()
);
create index if not exists form_checks_client_idx on api.form_checks(client_id);
create index if not exists form_checks_coach_idx on api.form_checks(coach_id);

create table if not exists api.uploads (
  id         uuid primary key default gen_random_uuid(),
  owner_id   uuid not null references api.users(id) on delete cascade,
  mime       text not null,
  byte_size  int not null,
  data       bytea not null,
  created_at timestamptz not null default now()
);

create table if not exists api.exercise_catalogue (
  id                 text primary key,
  name               text not null,
  body_part          text not null,
  equipment          text not null,
  target_muscle      text not null,
  secondary_muscles  text[] not null default '{}',
  category           text not null,
  difficulty         text,
  description        text,
  instructions       text[] not null default '{}',
  media_path         text,
  is_hold            boolean not null default false,
  is_assisted        boolean not null default false,
  track_by           text,
  needs_kit          text[] not null default '{}',
  source             text not null default 'opengym',
  source_license     text not null default 'MIT',
  source_attribution text,
  created_at         timestamptz not null default now()
);
create index if not exists exercise_catalogue_body_idx on api.exercise_catalogue(body_part, equipment);

create table if not exists api._migrations (
  name       text primary key,
  applied_at timestamptz not null default now()
);
