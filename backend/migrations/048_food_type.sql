-- What kind of food a catalogue row is.
--
-- The catalogue is name and numbers with no category, so each app guessed a
-- picture for a food from its name. The guess now lives on the row itself, and
-- a client can ask for one kind instead of paging through all of it.
--
-- The values are the ones the apps ask for:
--   poultry, meat, fish, eggs, dairy, carbs, vegetables, fruits, nuts, legumes, other

alter table api.foods
  add column if not exists food_type text not null default 'other';

do $$
begin
  if not exists (
    select 1 from pg_constraint
     where conname = 'foods_food_type_check'
       and conrelid = 'api.foods'::regclass
  ) then
    alter table api.foods
      add constraint foods_food_type_check check (food_type in (
        'poultry', 'meat', 'fish', 'eggs', 'dairy', 'carbs',
        'vegetables', 'fruits', 'nuts', 'legumes', 'other'));
  end if;
end
$$;

create index if not exists foods_food_type_idx on api.foods (food_type);

-- The backfill reads the name the way the apps did, with one difference: an
-- English word has to be a whole word, so "chickpea" is a legume and not a
-- chicken, while an Arabic word is matched inside the name, because Arabic
-- names carry prefixes and suffixes ("صدور دجاج", "بالدجاج").
-- The rules run in one order, so the first kind that matches wins.
update api.foods f
   set food_type = r.kind
  from (
    select id,
           case
             when hay ~* '\m(chicken|turkey|hen|poultry)\M'
               or hay like '%دجاج%' or hay like '%فراخ%' or hay like '%ديك%'
               or hay like '%تركي%'
               then 'poultry'
             when hay ~* '\m(fish|salmon|tuna|shrimp|prawn|sardine|cod|tilapia|seafood|mackerel|crab|lobster|anchovy|herring)\M'
               or hay like '%سمك%' or hay like '%سلمون%' or hay like '%تونة%'
               or hay like '%جمبري%' or hay like '%روبيان%' or hay like '%سردين%'
               or hay like '%ماكريل%'
               then 'fish'
             when hay ~* '\m(beef|pork|lamb|mutton|veal|bacon|ham|sausage|steak|meat|burger|salami|mince)\M'
               or hay like '%لحم%' or hay like '%لحمة%' or hay like '%بقري%'
               or hay like '%ضاني%' or hay like '%كبد%' or hay like '%سجق%'
               or hay like '%برجر%' or hay like '%مفروم%'
               then 'meat'
             -- "أبيض" (white) carries "بيض" inside it, so the egg rule has to
             -- say what it is not: "أرز أبيض" is rice, not eggs.
             when hay ~* '\m(egg|eggs|omelet|omelette)\M'
               or (hay like '%بيض%' and hay not like '%أبيض%' and hay not like '%ابيض%'
                   and hay not like '%بيضاء%')
               or hay like '%اومليت%' or hay like '%أومليت%'
               then 'eggs'
             when hay ~* '\m(nut|nuts|almond|walnut|cashew|pistachio|peanut|hazelnut|seed|seeds|sesame)\M'
               or hay like '%مكسرات%' or hay like '%لوز%' or hay like '%جوز%'
               or hay like '%كاجو%' or hay like '%فستق%' or hay like '%فول سوداني%'
               or hay like '%بندق%' or hay like '%سمسم%' or hay like '%بزر%'
               then 'nuts'
             when hay ~* '\m(milk|cheese|yogurt|yoghurt|cream|butter|labneh|kefir|mozzarella|feta)\M'
               or hay like '%لبن%' or hay like '%حليب%' or hay like '%جبن%'
               or hay like '%زبادي%' or hay like '%زبادى%' or hay like '%قشطة%'
               or hay like '%زبدة%' or hay like '%لبنة%'
               then 'dairy'
             when hay ~* '\m(lentil|lentils|bean|beans|chickpea|chickpeas|hummus|pea|peas|soy|tofu|falafel)\M'
               or hay like '%عدس%' or hay like '%فول%' or hay like '%حمص%'
               or hay like '%لوبيا%' or hay like '%بسلة%' or hay like '%بازلاء%'
               or hay like '%صويا%' or hay like '%توفو%' or hay like '%طعمية%'
               or hay like '%فلافل%'
               then 'legumes'
             when hay ~* '\m(fruit|apple|banana|orange|grape|berry|berries|mango|date|dates|fig|peach|pear|melon|watermelon|pineapple|lemon|kiwi|strawberry|strawberries|avocado|pomegranate|apricot|cherry)\M'
               or hay like '%تفاح%' or hay like '%موز%' or hay like '%برتقال%'
               or hay like '%عنب%' or hay like '%فراولة%' or hay like '%مانجو%'
               or hay like '%بلح%' or hay like '%تمر%' or hay like '%تين%'
               or hay like '%خوخ%' or hay like '%كمثرى%' or hay like '%بطيخ%'
               or hay like '%شمام%' or hay like '%أناناس%' or hay like '%اناناس%'
               or hay like '%ليمون%' or hay like '%كيوي%' or hay like '%رمان%'
               or hay like '%مشمش%' or hay like '%فاكهة%' or hay like '%أفوكادو%'
               then 'fruits'
             when hay ~* '\m(tomato|tomatoes|onion|garlic|carrot|cucumber|pepper|lettuce|spinach|broccoli|cabbage|zucchini|eggplant|mushroom|celery|radish|vegetable|vegetables|salad|herb|parsley|mint|okra|molokhia)\M'
               or hay like '%طماطم%' or hay like '%بصل%' or hay like '%توم%'
               or hay like '%ثوم%' or hay like '%جزر%' or hay like '%خيار%'
               or hay like '%فلفل%' or hay like '%خس%' or hay like '%سبانخ%'
               or hay like '%بروكلي%' or hay like '%كرنب%' or hay like '%كوسة%'
               or hay like '%باذنجان%' or hay like '%مشروم%' or hay like '%كرفس%'
               or hay like '%فجل%' or hay like '%خضار%' or hay like '%سلطة%'
               or hay like '%بقدونس%' or hay like '%نعناع%' or hay like '%ملوخية%'
               or hay like '%بامية%'
               then 'vegetables'
             when hay ~* '\m(rice|pasta|spaghetti|macaroni|noodle|noodles|bread|toast|bagel|bun|baguette|pita|tortilla|cracker|potato|potatoes|quinoa|oats|oat|corn|flour|cereal|fries)\M'
               or hay like '%أرز%' or hay like '%ارز%' or hay like '%رز%'
               or hay like '%مكرونة%' or hay like '%معكرونة%' or hay like '%مكرونه%'
               or hay like '%اسباجتي%' or hay like '%نودلز%' or hay like '%عيش%'
               or hay like '%خبز%' or hay like '%توست%' or hay like '%فينو%'
               or hay like '%بقسماط%' or hay like '%بطاطس%' or hay like '%بطاطا%'
               or hay like '%شوفان%' or hay like '%ذرة%' or hay like '%دقيق%'
               then 'carbs'
             else 'other'
           end as kind
      from (
        select id, lower(coalesce(name, '') || ' ' || coalesce(name_ar, '')) as hay
          from api.foods
      ) s
  ) r
 where f.id = r.id
   and f.food_type is distinct from r.kind;
