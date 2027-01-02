-- The Egyptian table the client app shows.
--
-- His instruction: the food catalogue is Egyptian food only, in Arabic, in the
-- portions an Egyptian household actually uses - a رغيف, a كوباية, a طبق, a
-- معلقة. The catalogue it replaces was the USDA seed, which is why he saw
-- foreign food with English names.
--
-- Where the numbers come from: nothing here is typed from memory. Every row
-- copies its per-100 g figures from the USDA SR Legacy row it names in
-- source_name, which is the same public-domain data this catalogue was already
-- seeded from. The portion is our own definition - how much a رغيف or a كوباية
-- weighs - and the app multiplies by it.
--
-- What is NOT here, on purpose: the composite dishes whose numbers no source we
-- hold gives - كشري, محشي, فتة, رز معمر, حواوشي, and ملوخية مطبوخة بالطشة.
-- Composing them from their ingredients would be inventing a recipe, so they are
-- left out until a published figure is chosen.

alter table api.foods
  add column if not exists portion_label text,
  add column if not exists portion_grams numeric(6,1),
  add column if not exists source_name text;

create index if not exists foods_source_idx on api.foods (source);

insert into api.foods (name, name_ar, kcal, protein_g, carbs_g, fat_g, source, food_type,
                       portion_label, portion_grams, source_name)
select s.name || ' (Egyptian table)', r.name_ar, s.kcal, s.protein_g, s.carbs_g, s.fat_g,
       'egypt', r.food_type, r.portion_label, r.portion_grams::numeric, s.name
  from (values
    ('فول مدمس', 'Broadbeans (fava beans), mature seeds, cooked, boiled, without salt', 'طبق', '150', 'legumes'),
    ('طعمية', 'Falafel, home-prepared', 'قرص', '30', 'legumes'),
    ('عدس', 'Lentils, mature seeds, cooked, boiled, without salt', 'كوباية', '200', 'legumes'),
    ('رز أبيض', 'Rice, white, long-grain, regular, enriched, cooked', 'كوباية', '150', 'carbs'),
    ('مكرونة', 'Pasta, cooked, enriched, without added salt', 'كوباية', '140', 'carbs'),
    ('بامية', 'Okra, raw', 'طبق', '200', 'vegetables'),
    ('ملوخية', 'Jute, potherb, raw', 'طبق', '200', 'vegetables'),
    ('باذنجان', 'Eggplant, raw', 'كوباية', '150', 'vegetables'),
    ('كوسة', 'Squash, summer, zucchini, includes skin, raw', 'كوباية', '150', 'vegetables'),
    ('طماطم', 'Tomatoes, red, ripe, raw, year round average', 'كوباية', '180', 'vegetables'),
    ('خيار', 'Cucumber, with peel, raw', 'كوباية', '120', 'vegetables'),
    ('بصل', 'Onions, raw', 'كوباية', '160', 'vegetables'),
    ('بطاطس', 'Potatoes, boiled, cooked without skin, flesh, without salt', 'كوباية', '150', 'carbs'),
    ('صدور فراخ', 'Chicken, broilers or fryers, breast, meat only, cooked, roasted', 'صدر', '120', 'poultry'),
    ('لحمة مفرومة', 'Beef, ground, 85% lean meat / 15% fat, patty, cooked, pan-broiled', 'طبق', '150', 'meat'),
    ('سمك بلطي', 'Fish, tilapia, cooked, dry heat', 'فيليه', '120', 'fish'),
    ('بيض', 'Egg, whole, cooked, hard-boiled', 'بيضة', '50', 'eggs'),
    ('جبنة قريش', 'Cheese, cottage, lowfat, 2% milkfat', 'كوباية', '200', 'dairy'),
    ('لبن', 'Milk, whole, 3.25% milkfat, with added vitamin D', 'كوباية', '240', 'dairy'),
    ('زبادي', 'Yogurt, plain, whole milk', 'كوباية', '200', 'dairy'),
    ('عيش بلدي', 'Bread, pita, whole-wheat', 'رغيف', '90', 'carbs'),
    ('تمر', 'Dates, medjool', 'حبة', '24', 'fruits'),
    ('عنب', 'Grapes, red or green (European type, such as Thompson seedless), raw', 'كوباية', '150', 'fruits'),
    ('بطيخ', 'Watermelon, raw', 'شريحة', '280', 'fruits'),
    ('موز', 'Bananas, raw', 'حبة', '118', 'fruits'),
    ('برتقال', 'Oranges, raw, all commercial varieties', 'حبة', '140', 'fruits'),
    ('مانجو', 'Mangos, raw', 'حبة', '200', 'fruits'),
    ('زيت زيتون', 'Oil, olive, salad or cooking', 'معلقة', '14', 'other'),
    ('سمنة', 'Butter, Clarified butter (ghee)', 'معلقة', '13', 'other'),
    ('عسل', 'Honey', 'معلقة', '21', 'other'),
    ('فول سوداني', 'Peanuts, all types, dry-roasted, without salt', 'كوباية', '140', 'nuts'),
    ('حمص', 'Chickpeas (garbanzo beans, bengal gram), mature seeds, cooked, boiled, without salt', 'كوباية', '165', 'legumes')
  ) as r(name_ar, source_name, portion_label, portion_grams, food_type)
  join api.foods s on s.name = r.source_name
 where not exists (
   select 1 from api.foods f where f.source = 'egypt' and f.name_ar = r.name_ar
 );
