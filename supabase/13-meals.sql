-- ============================================================
-- 13 - Meals: food items, the client's log, meal photos, targets
-- Run after supabase/schema.sql (and after 12-catalogue-ar.sql if you use it).
--
-- Design rules this file enforces:
-- 1. Every logged entry carries its own numbers, frozen at log time. A catalogue
--    food can change or disappear; history does not. A free-text meal is a first
--    class row with its own numbers, never a zero.
-- 2. Food data provenance travels with the row: source, licence, attribution.
--    Open Food Facts is a live lookup only; nothing derived from it is shipped.
-- 3. Targets are versioned by effective date and are only effective once the
--    coach approves them. A suggestion is stored with source = 'suggested' and
--    approved_at null, and the app never reads it as the client's target.
-- ============================================================

begin;

-- Arabic name search needs trigrams; 12-catalogue-ar.sql creates it too, and this
-- is idempotent so the order of the two files does not matter.
create extension if not exists pg_trgm;

-- ------------------------------------------------------------
-- food items: USDA (public domain) shipped, coach/client entries owned by him,
-- Open Food Facts cached from a live barcode lookup with its licence recorded
-- ------------------------------------------------------------
create table if not exists public.food_items (
  id             uuid primary key default gen_random_uuid(),
  source         text not null check (source in ('usda','off','coach','client')),
  source_id      text,                                  -- FDC id, OFF barcode, or null
  barcode        text,
  name           text not null,
  name_ar        text,
  brand          text,
  basis          text not null default '100g' check (basis in ('100g','100ml','serving')),
  energy_kcal    numeric(8,2) not null check (energy_kcal >= 0),
  protein_g      numeric(8,2) not null default 0 check (protein_g >= 0),
  carb_g         numeric(8,2) not null default 0 check (carb_g >= 0),
  fat_g          numeric(8,2) not null default 0 check (fat_g >= 0),
  fibre_g        numeric(8,2) check (fibre_g >= 0),
  serving_grams  numeric(10,2) check (serving_grams > 0),
  micros         jsonb not null default '{}'::jsonb,     -- anything beyond the six above
  license        text,                                   -- 'public-domain' | 'ODbL-1.0' | 'own'
  attribution    text,
  source_url     text,
  created_by     uuid references public.profiles (id) on delete set null,
  is_verified    boolean not null default false,         -- coach-checked Egyptian foods
  created_at     timestamptz not null default now(),
  unique (source, source_id)
);

create index if not exists food_items_name_idx on public.food_items (lower(name));
create index if not exists food_items_barcode_idx on public.food_items (barcode);
create index if not exists food_items_name_ar_trgm on public.food_items using gin (name_ar gin_trgm_ops);

-- ------------------------------------------------------------
-- meal photos: what the client sends the coach
-- ------------------------------------------------------------
create table if not exists public.meal_photos (
  id           uuid primary key default gen_random_uuid(),
  client_id    uuid not null references public.profiles (id) on delete cascade,
  coach_id     uuid references public.coaches (id) on delete set null,
  eaten_on     date not null default current_date,
  meal_slot    text not null check (meal_slot in ('breakfast','lunch','dinner','snack')),
  storage_path text not null,                            -- path inside the 'meals' bucket
  caption      text,
  status       text not null default 'sent' check (status in ('sent','reviewed')),
  reviewed_at  timestamptz,
  created_at   timestamptz not null default now()
);

create index if not exists meal_photos_client_day_idx
  on public.meal_photos (client_id, eaten_on desc);
create index if not exists meal_photos_coach_idx
  on public.meal_photos (coach_id, eaten_on desc);

-- ------------------------------------------------------------
-- the client's log: one row per thing eaten, with a frozen snapshot
-- ------------------------------------------------------------
create table if not exists public.meal_entries (
  id           uuid primary key default gen_random_uuid(),
  client_id    uuid not null references public.profiles (id) on delete cascade,
  coach_id     uuid references public.coaches (id) on delete set null,
  eaten_on     date not null default current_date,
  meal_slot    text not null check (meal_slot in ('breakfast','lunch','dinner','snack')),
  position     int not null default 0,
  food_id      uuid references public.food_items (id) on delete set null,
  photo_id     uuid references public.meal_photos (id) on delete set null,
  -- what was eaten, in words. For a free-text meal this is the only name there is.
  name         text not null,
  brand        text,
  amount       numeric(10,2) not null check (amount > 0),
  unit         text not null default 'g',
  grams        numeric(10,2) check (grams > 0),
  -- the snapshot: required, so a row can never mean "zero calories by accident"
  energy_kcal  numeric(8,2) not null check (energy_kcal >= 0),
  protein_g    numeric(8,2) not null default 0 check (protein_g >= 0),
  carb_g       numeric(8,2) not null default 0 check (carb_g >= 0),
  fat_g        numeric(8,2) not null default 0 check (fat_g >= 0),
  fibre_g      numeric(8,2),
  snapshot     jsonb not null default '{}'::jsonb,        -- what the numbers were computed from
  is_estimate  boolean not null default false,
  note         text,
  created_at   timestamptz not null default now()
);

create index if not exists meal_entries_client_day_idx
  on public.meal_entries (client_id, eaten_on desc, meal_slot, position);
create index if not exists meal_entries_coach_idx
  on public.meal_entries (coach_id, eaten_on desc);

-- ------------------------------------------------------------
-- targets: versioned, and only effective once the coach approved them
-- ------------------------------------------------------------
create table if not exists public.nutrition_targets (
  id             uuid primary key default gen_random_uuid(),
  client_id      uuid not null references public.profiles (id) on delete cascade,
  coach_id       uuid references public.coaches (id) on delete set null,
  effective_from date not null default current_date,
  energy_kcal    numeric(8,2) not null check (energy_kcal > 0),
  protein_g      numeric(8,2) not null check (protein_g >= 0),
  carb_g         numeric(8,2) not null check (carb_g >= 0),
  fat_g          numeric(8,2) not null check (fat_g >= 0),
  fibre_g        numeric(8,2),
  -- 'coach' = he typed or approved it; 'suggested' = computed, not yet a target
  source         text not null default 'coach' check (source in ('coach','suggested')),
  approved_at    timestamptz,
  approved_by    uuid references public.profiles (id) on delete set null,
  created_at     timestamptz not null default now(),
  unique (client_id, effective_from)
);

create index if not exists nutrition_targets_client_idx
  on public.nutrition_targets (client_id, effective_from desc);

-- The one row the app treats as the client's current target: approved only.
create or replace view public.current_nutrition_target as
  select distinct on (client_id)
         client_id, effective_from, energy_kcal, protein_g, carb_g, fat_g, fibre_g
    from public.nutrition_targets
   where approved_at is not null
   order by client_id, effective_from desc;

-- ------------------------------------------------------------
-- coach linkage: filled from the client's active subscription, like meal photos
-- ------------------------------------------------------------
create or replace function public.fill_coach_on_meal()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if new.coach_id is null then
    select coach_id into new.coach_id
      from public.subscriptions
     where client_id = new.client_id and status = 'active'
     limit 1;
  end if;
  return new;
end $$;

drop trigger if exists meal_entries_fill_coach on public.meal_entries;
create trigger meal_entries_fill_coach
  before insert on public.meal_entries
  for each row execute function public.fill_coach_on_meal();

drop trigger if exists nutrition_targets_fill_coach on public.nutrition_targets;
create trigger nutrition_targets_fill_coach
  before insert on public.nutrition_targets
  for each row execute function public.fill_coach_on_meal();

-- ------------------------------------------------------------
-- row level security
-- ------------------------------------------------------------
alter table public.food_items        enable row level security;
alter table public.meal_photos       enable row level security;
alter table public.meal_entries      enable row level security;
alter table public.nutrition_targets enable row level security;

grant select on public.food_items to authenticated;
grant insert, update on public.food_items to authenticated;   -- coach and client may add their own foods
grant select, insert, update, delete on public.meal_photos to authenticated;
grant select, insert, update, delete on public.meal_entries to authenticated;
grant select, insert, update on public.nutrition_targets to authenticated;
grant select on public.current_nutrition_target to authenticated;

-- food items: everyone reads the catalogue, a person edits only what he created
drop policy if exists food_items_read on public.food_items;
create policy food_items_read on public.food_items
  for select to authenticated using (true);

drop policy if exists food_items_insert_own on public.food_items;
create policy food_items_insert_own on public.food_items
  for insert to authenticated with check (created_by = auth.uid());

drop policy if exists food_items_update_own on public.food_items;
create policy food_items_update_own on public.food_items
  for update to authenticated
  using (created_by = auth.uid()) with check (created_by = auth.uid());

-- photos: the client owns his, the coach sees the ones sent to him
drop policy if exists meal_photos_party on public.meal_photos;
create policy meal_photos_party on public.meal_photos
  for select to authenticated
  using (client_id = auth.uid() or coach_id = auth.uid());

drop policy if exists meal_photos_client_write on public.meal_photos;
create policy meal_photos_client_write on public.meal_photos
  for all to authenticated
  using (client_id = auth.uid()) with check (client_id = auth.uid());

drop policy if exists meal_photos_coach_update on public.meal_photos;
create policy meal_photos_coach_update on public.meal_photos
  for update to authenticated
  using (coach_id = auth.uid()) with check (coach_id = auth.uid());

-- entries: same split, and the coach never writes the client's log
drop policy if exists meal_entries_party on public.meal_entries;
create policy meal_entries_party on public.meal_entries
  for select to authenticated
  using (client_id = auth.uid() or coach_id = auth.uid());

drop policy if exists meal_entries_client_write on public.meal_entries;
create policy meal_entries_client_write on public.meal_entries
  for all to authenticated
  using (client_id = auth.uid()) with check (client_id = auth.uid());

-- targets: the client reads his own, only the coach writes them
drop policy if exists nutrition_targets_read on public.nutrition_targets;
create policy nutrition_targets_read on public.nutrition_targets
  for select to authenticated
  using (client_id = auth.uid() or coach_id = auth.uid());

drop policy if exists nutrition_targets_coach_write on public.nutrition_targets;
create policy nutrition_targets_coach_write on public.nutrition_targets
  for all to authenticated
  using (coach_id = auth.uid()) with check (coach_id = auth.uid() and public.is_my_client(client_id));

commit;
