-- The Egyptian table, second batch.
--
-- Same rule as the first: every figure is copied from the USDA SR Legacy row
-- named in source_name, and the portion is our own definition of how much a
-- كوباية or a طبق or a حبة holds.
insert into api.foods (name, name_ar, kcal, protein_g, carbs_g, fat_g, source, food_type,
                       portion_label, portion_grams, source_name)
select s.name || ' (Egyptian table)', r.name_ar, s.kcal, s.protein_g, s.carbs_g, s.fat_g,
       'egypt', r.food_type, r.portion_label, r.portion_grams::numeric, s.name
  from (values
    ('فاصوليا بيضاء', 'Beans, white, mature seeds, cooked, boiled, without salt', 'طبق', '200', 'legumes'),
    ('لوبيا', 'Cowpeas, common (blackeyes, crowder, southern), mature seeds, cooked, boiled, without salt', 'طبق', '200', 'legumes'),
    ('سبانخ', 'Spinach, raw', 'كوباية', '180', 'vegetables'),
    ('قرنبيط', 'Cauliflower, raw', 'كوباية', '150', 'vegetables'),
    ('جزر', 'Carrots, raw', 'كوباية', '150', 'vegetables'),
    ('فلفل أخضر', 'Peppers, sweet, green, raw', 'كوباية', '150', 'vegetables'),
    ('ثوم', 'Garlic, raw', 'فص', '3', 'vegetables'),
    ('ليمون', 'Lemons, raw, without peel', 'حبة', '60', 'fruits'),
    ('جوافة', 'Guavas, common, raw', 'حبة', '100', 'fruits'),
    ('رمان', 'Pomegranates, raw', 'حبة', '150', 'fruits'),
    ('تين', 'Figs, raw', 'حبة', '50', 'fruits'),
    ('مشمش', 'Apricots, raw', 'حبة', '35', 'fruits'),
    ('فراولة', 'Strawberries, raw', 'كوباية', '150', 'fruits'),
    ('بسلة', 'Peas, green, cooked, boiled, drained, without salt', 'كوباية', '160', 'vegetables'),
    ('عسل أسود', 'Molasses', 'معلقة', '20', 'other'),
    ('سميد', 'Semolina, unenriched', 'كوباية', '160', 'carbs'),
    ('برغل', 'Bulgur, cooked', 'كوباية', '180', 'carbs'),
    ('وراك فراخ', 'Chicken, broilers or fryers, thigh, meat only, cooked, roasted', 'فخدة', '110', 'poultry'),
    ('سردين', 'Fish, sardine, Atlantic, canned in oil, drained solids with bone', 'علبة', '90', 'fish')
  ) as r(name_ar, source_name, portion_label, portion_grams, food_type)
  join api.foods s on s.name = r.source_name
 where not exists (
   select 1 from api.foods f where f.source = 'egypt' and f.name_ar = r.name_ar
 );
