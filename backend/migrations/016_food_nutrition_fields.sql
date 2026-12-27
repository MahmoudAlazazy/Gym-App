-- Foods carry fibre and sugar, not only the four macros.
--
-- The catalogue seed (seeds/food_catalogue.sql) comes from USDA FoodData
-- Central, which reports both per 100 g. A client watching carbs needs the two
-- apart from total carbs, and a search result that cannot show them is a row
-- he has to look up somewhere else.
alter table api.foods
  add column if not exists fibre_g numeric(6,1),
  add column if not exists sugar_g numeric(6,1);

-- The meal screens search the Arabic name as well as the English one.
create index if not exists foods_name_ar_idx on api.foods (lower(name_ar));
