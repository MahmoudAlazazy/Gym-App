-- ============================================================
-- 13 - Meals: food items, the client's log, meal photos, targets
-- Run after supabase/schema.sql (and after 12-catalogue-ar.sql if you use it).
--
-- Two shapes have to coexist here: a project that never ran this file has
-- public.meal_photos from schema.sql (coach_id NOT NULL, meal_type, note,
-- calories, taken_at), and a fresh one gets the shape below. So the table is
-- created if missing and then brought to the same shape with idempotent
-- alter table statements, and the indexes are created after that, not before.
--
-- One deliberate change to an existing constraint: meal_photos.coach_id keeps
-- its cascade from schema.sql only if you want a deleted coach to take his
-- clients' photos with him. This file replaces that foreign key with
-- on delete set null, because removing a coach must never delete the client's
-- own food history. The constraint is found by column, not by name, so it works
-- whatever schema.sql called it.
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

-- ------------------------------------------------------------
-- 0. Preconditions. Refuse rather than half-apply on a project that is
--    not ready, the same way 18 and 19 do.
-- ------------------------------------------------------------
do $$
declare
  v_missing text;
  v_no_rls  text;
begin
  select string_agg(t, ', ') into v_missing
    from unnest(array['profiles','coaches','subscriptions']) t
   where not exists (select 1 from information_schema.tables
                      where table_schema = 'public' and table_name = t);
  if v_missing is not null then
    raise exception 'STOP: these tables are missing: %. Run schema.sql first.', v_missing;
  end if;

  select string_agg(c.relname, ', ') into v_no_rls
    from pg_class c
    join pg_namespace n on n.oid = c.relnamespace
   where n.nspname = 'public'
     and c.relname in ('profiles','coaches','subscriptions')
     and not c.relrowsecurity;
  if v_no_rls is not null then
    raise exception 'STOP: row level security is off on %.', v_no_rls;
  end if;
end $$;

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

-- The shape the app writes, added to a table that may already exist from
-- schema.sql. Nothing is dropped and nothing is renamed: meal_type, note,
-- calories and taken_at stay where they are.
alter table public.meal_photos
  add column if not exists eaten_on   date not null default current_date,
  add column if not exists meal_slot  text not null default 'lunch',
  add column if not exists caption    text,
  add column if not exists status     text not null default 'sent',
  add column if not exists reviewed_at timestamptz;

-- A client's own photo has no coach yet; the trigger below fills him in.
alter table public.meal_photos alter column coach_id drop not null;

do $$
begin
  if not exists (select 1 from pg_constraint
                  where conrelid = 'public.meal_photos'::regclass
                    and conname = 'meal_photos_meal_slot_check') then
    alter table public.meal_photos add constraint meal_photos_meal_slot_check
      check (meal_slot in ('breakfast','lunch','dinner','snack'));
  end if;
  if not exists (select 1 from pg_constraint
                  where conrelid = 'public.meal_photos'::regclass
                    and conname = 'meal_photos_status_check') then
    alter table public.meal_photos add constraint meal_photos_status_check
      check (status in ('sent','reviewed'));
  end if;
end $$;

-- Backfill from the old columns, so a photo sent in March does not read as
-- today at lunch. Guarded twice: it only touches rows that still look
-- unbackfilled (eaten_on still on the default date while taken_at says
-- otherwise, meal_slot still on the default while meal_type says otherwise),
-- and it only runs when the old columns exist at all, so it is safe on a fresh
-- project and safe to run again.
do $$
begin
  if exists (select 1 from information_schema.columns
              where table_schema = 'public' and table_name = 'meal_photos'
                and column_name = 'taken_at') then
    update public.meal_photos
       set eaten_on = taken_at::date
     where taken_at is not null
       and eaten_on = current_date
       and taken_at::date <> current_date;
  end if;

  if exists (select 1 from information_schema.columns
              where table_schema = 'public' and table_name = 'meal_photos'
                and column_name = 'meal_type') then
    update public.meal_photos
       set meal_slot = meal_type
     where meal_slot = 'lunch'
       and meal_type in ('breakfast', 'dinner', 'snack');
  end if;
end $$;

-- The coach side reads by day, so this one is on eaten_on. Its name is its own:
-- schema.sql already has meal_photos_coach_idx on (coach_id, created_at desc),
-- and reusing that name would have made this index silently never build.
create index if not exists meal_photos_coach_day_idx
  on public.meal_photos (coach_id, eaten_on desc);
create index if not exists meal_photos_client_day_idx
  on public.meal_photos (client_id, eaten_on desc);

-- The coach foreign key: on delete set null, not cascade. Found by column, so
-- it works whatever the constraint is called and however many times this runs.
do $$
declare
  v_attnum  smallint;
  v_setnull boolean;
  v_con     record;
begin
  select attnum into v_attnum
    from pg_attribute
   where attrelid = 'public.meal_photos'::regclass and attname = 'coach_id';

  select exists (
    select 1 from pg_constraint
     where conrelid = 'public.meal_photos'::regclass
       and contype = 'f'
       and confrelid = 'public.coaches'::regclass
       and conkey = array[v_attnum]
       and confdeltype = 'n'
  ) into v_setnull;

  if not v_setnull then
    for v_con in
      select conname from pg_constraint
       where conrelid = 'public.meal_photos'::regclass
         and contype = 'f'
         and confrelid = 'public.coaches'::regclass
         and conkey = array[v_attnum]
    loop
      execute format('alter table public.meal_photos drop constraint %I', v_con.conname);
    end loop;
    alter table public.meal_photos
      add constraint meal_photos_coach_id_set_null
      foreign key (coach_id) references public.coaches (id) on delete set null;
  end if;
end $$;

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

drop trigger if exists meal_photos_fill_coach on public.meal_photos;
create trigger meal_photos_fill_coach
  before insert on public.meal_photos
  for each row execute function public.fill_coach_on_meal();

drop trigger if exists nutrition_targets_fill_coach on public.nutrition_targets;
create trigger nutrition_targets_fill_coach
  before insert on public.nutrition_targets
  for each row execute function public.fill_coach_on_meal();

-- ------------------------------------------------------------
-- the meals bucket: private, the client's own folder
-- ------------------------------------------------------------
insert into storage.buckets (id, name, public)
values ('meals', 'meals', false)
on conflict (id) do nothing;

drop policy if exists meals_insert_own on storage.objects;
create policy meals_insert_own on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'meals'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists meals_select_party on storage.objects;
create policy meals_select_party on storage.objects
  for select to authenticated
  using (
    bucket_id = 'meals'
    and (
      (storage.foldername(name))[1] = auth.uid()::text
      or exists (
        select 1 from public.meal_photos p
         where p.storage_path = storage.objects.name
           and p.coach_id = auth.uid()
      )
    )
  );

drop policy if exists meals_delete_own on storage.objects;
create policy meals_delete_own on storage.objects
  for delete to authenticated
  using (
    bucket_id = 'meals'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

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

-- A client may put his own suggestion in, and only as a suggestion: source
-- 'suggested' with no approval. That is what makes "the app suggests, the coach
-- approves" work without the app needing the coach's session.
drop policy if exists nutrition_targets_client_suggest on public.nutrition_targets;
create policy nutrition_targets_client_suggest on public.nutrition_targets
  for insert to authenticated
  with check (
    client_id = auth.uid()
    and source = 'suggested'
    and approved_at is null
    and approved_by is null
  );

drop policy if exists nutrition_targets_coach_write on public.nutrition_targets;
create policy nutrition_targets_coach_write on public.nutrition_targets
  for all to authenticated
  using (coach_id = auth.uid()) with check (coach_id = auth.uid() and public.is_my_client(client_id));

-- ------------------------------------------------------------
-- 9. Self-check: everything this file promised is there.
-- ------------------------------------------------------------
do $$
declare
  v_missing text;
begin
  select string_agg(x, ', ') into v_missing
    from (
      select 'food_items' as x
       where not exists (select 1 from information_schema.tables
                          where table_schema='public' and table_name='food_items')
      union all
      select 'meal_entries'
       where not exists (select 1 from information_schema.tables
                          where table_schema='public' and table_name='meal_entries')
      union all
      select 'nutrition_targets'
       where not exists (select 1 from information_schema.tables
                          where table_schema='public' and table_name='nutrition_targets')
      union all
      select 'current_nutrition_target'
       where not exists (select 1 from information_schema.views
                          where table_schema='public' and table_name='current_nutrition_target')
      union all
      select 'meal_photos.eaten_on'
       where not exists (select 1 from information_schema.columns
                          where table_schema='public' and table_name='meal_photos'
                            and column_name='eaten_on')
      union all
      select 'meal_photos.meal_slot'
       where not exists (select 1 from information_schema.columns
                          where table_schema='public' and table_name='meal_photos'
                            and column_name='meal_slot')
      union all
      select 'meal_photos_coach_day_idx'
       where not exists (select 1 from pg_indexes
                          where schemaname='public' and tablename='meal_photos'
                            and indexname='meal_photos_coach_day_idx')
      union all
      select 'meals bucket'
       where not exists (select 1 from storage.buckets where id='meals')
    ) q;
  if v_missing is not null then
    raise exception 'STOP: this file did not finish: %', v_missing;
  end if;

  if exists (select 1 from information_schema.columns
              where table_schema='public' and table_name='meal_photos'
                and column_name='coach_id' and is_nullable='NO') then
    raise exception 'STOP: meal_photos.coach_id is still NOT NULL';
  end if;

  if not exists (select 1
                   from pg_constraint c
                   join pg_attribute a
                     on a.attrelid = c.conrelid and a.attnum = any (c.conkey)
                  where c.conrelid = 'public.meal_photos'::regclass
                    and c.contype = 'f'
                    and c.confrelid = 'public.coaches'::regclass
                    and a.attname = 'coach_id'
                    and c.confdeltype = 'n') then
    raise exception 'STOP: meal_photos.coach_id still deletes with the coach';
  end if;
end $$;

commit;
