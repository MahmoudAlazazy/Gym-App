-- A logged meal carries what the client actually entered.
--
-- The client's log shows a portion ("200 g", "1 plate") and whether the numbers
-- were estimated, plus the brand and the fibre for a food he picked. The table
-- only had grams and the four macros, so those four facts had nowhere to live
-- and the screen would have had to invent them.
alter table api.meal_entries
  add column if not exists amount numeric,
  add column if not exists unit text,
  add column if not exists is_estimate boolean not null default false,
  add column if not exists brand text,
  add column if not exists fibre_g numeric,
  add column if not exists food_id uuid references api.foods(id) on delete set null;

comment on column api.meal_entries.amount is 'The portion the client typed, in `unit`. grams stays the weight when it is known.';
comment on column api.meal_entries.is_estimate is 'True when the numbers were estimated rather than read off a label.';
