-- A coach's nutrition plan for one client, built out of the food catalogue.
--
-- The plan is a tree: the plan, its meals (breakfast, lunch, whatever the coach
-- names them), and the foods in each meal with the amount he set. The numbers
-- on an item are the catalogue food's per-100 g values scaled to that amount,
-- worked out by the server when the coach saves, so the client reads the same
-- arithmetic the coach saw and a later change to the catalogue cannot silently
-- rewrite a plan that was already sent.
create table if not exists api.nutrition_plans (
  id         uuid primary key default gen_random_uuid(),
  coach_id   uuid not null references api.users(id) on delete cascade,
  client_id  uuid not null references api.users(id) on delete cascade,
  title      text not null,
  note       text,
  status     text not null default 'draft' check (status in ('draft','sent')),
  sent_at    timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists nutrition_plans_client_idx on api.nutrition_plans (client_id, sent_at desc);
create index if not exists nutrition_plans_coach_idx on api.nutrition_plans (coach_id, created_at desc);

create table if not exists api.nutrition_plan_meals (
  id         uuid primary key default gen_random_uuid(),
  plan_id    uuid not null references api.nutrition_plans(id) on delete cascade,
  name       text not null,
  note       text,
  position   int not null default 0,
  created_at timestamptz not null default now()
);
create index if not exists nutrition_plan_meals_plan_idx on api.nutrition_plan_meals (plan_id, position);

create table if not exists api.nutrition_plan_items (
  id         uuid primary key default gen_random_uuid(),
  meal_id    uuid not null references api.nutrition_plan_meals(id) on delete cascade,
  food_id    uuid references api.foods(id) on delete set null,
  name       text not null,
  name_ar    text,
  amount_g   numeric(7,1) not null,
  kcal       numeric(7,1),
  protein_g  numeric(6,1),
  carbs_g    numeric(6,1),
  fat_g      numeric(6,1),
  fibre_g    numeric(6,1),
  sugar_g    numeric(6,1),
  position   int not null default 0,
  created_at timestamptz not null default now()
);
create index if not exists nutrition_plan_items_meal_idx on api.nutrition_plan_items (meal_id, position);

-- The client's own tick: he ate this meal on this day. One row per meal per day,
-- so a second tap is the same fact and not a duplicate.
create table if not exists api.nutrition_plan_meal_logs (
  id          uuid primary key default gen_random_uuid(),
  meal_id     uuid not null references api.nutrition_plan_meals(id) on delete cascade,
  client_id   uuid not null references api.users(id) on delete cascade,
  eaten_on    date not null,
  created_at  timestamptz not null default now(),
  unique (meal_id, client_id, eaten_on)
);
create index if not exists nutrition_plan_meal_logs_client_idx on api.nutrition_plan_meal_logs (client_id, eaten_on);
