#!/usr/bin/env python3
"""Build seeds/food_catalogue.sql from the USDA FoodData Central SR Legacy CSVs.

Source (public domain, per-100 g values):
  https://fdc.nal.usda.gov/fdc-datasets/FoodData_Central_sr_legacy_food_csv_2018-04.zip

Usage:
  curl -O <the zip above> && unzip it somewhere, then
  python3 build_food_catalogue.py <dir-with-the-csvs> > food_catalogue.sql

Filters: keep a food only when it has calories, protein, carbs and fat; drop
baby foods, spices and herbs, alcoholic drinks, the "NS as to / NFS"
placeholders and names over 110 characters. Every value is the source's own
number rounded to one decimal; nothing is estimated. name_ar translates the
source description for the everyday foods an Egyptian client searches for.
"""
import csv, json, re, sys

SRC = sys.argv[1] if len(sys.argv) > 1 else '.'

AR = [
 # grains, bread, pasta
 (r'^Rice, white, long-grain, regular, cooked', 'أرز أبيض مطبوخ', 'without salt', None),
 (r'^Rice, brown, long-grain, cooked', 'أرز بني مطبوخ', None, None),
 (r'^Rice, white, medium-grain, cooked', 'أرز متوسط الحبة مطبوخ', None, None),
 (r'^Bread, pita, white', 'عيش بلدي (بيتا)', None, None),
 (r'^Bread, pita, whole-wheat', 'عيش بلدي أسمر', None, None),
 (r'^Bread, white, commercially prepared', 'توست أبيض', None, 'low sodium'),
 (r'^Bread, whole-wheat, commercially prepared', 'توست أسمر', None, 'toasted'),
 (r'^Pasta, cooked, enriched, without added salt', 'مكرونة مسلوقة', None, None),
 (r'^Pasta, whole-wheat, cooked', 'مكرونة سمراء مسلوقة', None, None),
 (r'^Couscous, cooked', 'كسكس مطبوخ', None, None),
 (r'^Bulgur, cooked', 'برغل مطبوخ', None, None),
 (r'^Oats', 'شوفان', None, None),
 (r'^Quinoa, cooked', 'كينوا مطبوخة', None, None),
 (r'^Cornmeal, degermed, enriched, yellow', 'دقيق ذرة أصفر', None, None),
 # legumes
 (r'^Broadbeans \(fava beans\), mature seeds, cooked, boiled, without salt', 'فول مدمس', None, None),
 (r'^Broadbeans \(fava beans\), mature seeds, canned', 'فول مدمس معلب', None, None),
 (r'^Broadbeans \(fava beans\), mature seeds, raw', 'فول نيء', None, None),
 (r'^Beans, fava, in pod, raw', 'فول أخضر بالقرون', None, None),
 (r'^Falafel, home-prepared', 'طعمية (فلافل)', None, None),
 (r'^Lentils, mature seeds, cooked, boiled, without salt', 'عدس مطبوخ', None, None),
 (r'^Lentils, raw', 'عدس نيء', None, None),
 (r'^Chickpeas .*mature seeds, cooked, boiled, without salt', 'حمص مسلوق', None, None),
 (r'^Hummus, home prepared', 'حمص بالطحينة', None, None),
 (r'^Beans, white, mature seeds, cooked, boiled, without salt', 'فاصوليا بيضاء مطبوخة', None, None),
 (r'^Beans, kidney, all types, mature seeds, cooked, boiled, without salt', 'فاصوليا حمراء مطبوخة', None, None),
 (r'^Beans, black, mature seeds, cooked, boiled, without salt', 'فاصوليا سوداء مطبوخة', None, None),
 (r'^Beans, snap, green, cooked, boiled, drained, without salt', 'فاصوليا خضراء مطبوخة', None, None),
 (r'^Peas, green, cooked, boiled, drained, without salt', 'بسلة مسلوقة', None, None),
 (r'^Soybeans, mature cooked, boiled, without salt', 'فول صويا مسلوق', None, None),
 # vegetables
 (r'^Okra, cooked, boiled, drained, without salt', 'بامية مطبوخة', None, None),
 (r'^Okra, raw', 'بامية نيئة', None, None),
 (r'^Jute, potherb, cooked, boiled, drained, without salt', 'ملوخية مطبوخة', None, None),
 (r'^Jute, potherb, raw', 'ملوخية ورق نيء', None, None),
 (r'^Eggplant, cooked, boiled, drained, without salt', 'باذنجان مسلوق', None, None),
 (r'^Eggplant, raw', 'باذنجان نيء', None, None),
 (r'^Squash, summer, all varieties, cooked, boiled, drained, without salt', 'كوسة مطبوخة', None, None),
 (r'^Tomatoes, red, ripe, raw, year round average', 'طماطم نيئة', None, None),
 (r'^Tomato products, canned, paste, without salt added', 'صلصة طماطم مركزة', None, None),
 (r'^Tomato sauce, canned, no salt added', 'صلصة طماطم', None, None),
 (r'^Cucumber, with peel, raw', 'خيار نيء', None, None),
 (r'^Potatoes, boiled, cooked in skin, flesh, without salt', 'بطاطس مسلوقة', None, None),
 (r'^Potatoes, french fried, all types, salt added in processing, frozen, unprepared', 'بطاطس مقلية مجمدة', None, None),
 (r'^Sweet potato, cooked, boiled, without skin', 'بطاطا مسلوقة', None, None),
 (r'^Onions, raw', 'بصل نيء', None, None),
 (r'^Onions, spring or scallions', 'بصل أخضر', None, None),
 (r'^Garlic, raw', 'ثوم نيء', None, None),
 (r'^Carrots, raw', 'جزر نيء', None, None),
 (r'^Cabbage, raw', 'كرنب نيء', None, None),
 (r'^Lettuce, cos or romaine, raw', 'خس روماني', None, None),
 (r'^Spinach, raw', 'سبانخ نيئة', None, None),
 (r'^Spinach, cooked, boiled, drained, without salt', 'سبانخ مطبوخة', None, None),
 (r'^Coriander \(cilantro\) leaves, raw', 'كزبرة خضراء', None, None),
 (r'^Parsley, fresh', 'بقدونس', None, None),
 (r'^Peppers, sweet, green, raw', 'فلفل أخضر', None, None),
 (r'^Mushrooms, white, raw', 'مشروم نيء', None, None),
 (r'^Cauliflower, raw', 'قرنبيط نيء', None, None),
 (r'^Beets, raw', 'بنجر نيء', None, None),
 (r'^Turnips, raw', 'لفت نيء', None, None),
 (r'^Radishes, raw', 'فجل نيء', None, None),
 (r'^Leeks, \(bulb and lower leaf-portion\), raw', 'كرات نيء', None, None),
 (r'^Pumpkin, raw', 'قرع عسلي نيء', None, None),
 (r'^Corn, sweet, yellow, cooked, boiled, drained, without salt', 'ذرة مسلوقة', None, None),
 # fruit
 (r'^Dates, medjool', 'تمر مجدول', None, None),
 (r'^Dates, deglet noor', 'تمر دقلة نور', None, None),
 (r'^Bananas, raw', 'موز', None, None),
 (r'^Mangos, raw', 'مانجا', None, None),
 (r'^Watermelon, raw', 'بطيخ', None, None),
 (r'^Oranges, raw, all commercial varieties', 'برتقان', None, None),
 (r'^Orange juice, raw', 'عصير برتقان', None, None),
 (r'^Apples, raw, with skin', 'تفاح', None, None),
 (r'^Grapes, red or green', 'عنب', None, None),
 (r'^Figs, raw', 'تين', None, None),
 (r'^Strawberries, raw', 'فراولة', None, None),
 (r'^Peaches, ', 'خوخ', 'raw', 'canned'),
 (r'^Pears, raw', 'كمثرى', None, None),
 (r'^Apricots, raw', 'مشمش', None, None),
 (r'^Pomegranates, raw', 'رمان', None, None),
 (r'^Melons, cantaloupe, raw', 'كنتالوب', None, None),
 (r'^Lemons, raw, without peel', 'ليمون', None, None),
 (r'^Pineapple, raw, all varieties', 'أناناس', None, None),
 # meat, poultry, fish, eggs
 (r'^Chicken, broilers or fryers, breast, meat only, cooked, roasted', 'صدور فراخ مشوية', None, None),
 (r'^Chicken, broilers or fryers, breast, meat and skin, raw', 'صدور فراخ بالجلد نيئة', None, None),
 (r'^Chicken, broilers or fryers, thigh, meat only, cooked, roasted', 'فخدة فراخ مشوية', None, None),
 (r'^Chicken, broilers or fryers, dark meat, drumstick, meat only, cooked, roasted', 'وراك فراخ مشوية', None, None),
 (r'^Chicken, broilers or fryers, wing, meat and skin, cooked, roasted', 'أجنحة فراخ مشوية', None, None),
 (r'^Chicken, roasting, meat and skin, cooked, roasted', 'فراخ مشوية بالجلد', None, None),
 (r'^Chicken, liver, all classes, cooked, simmered', 'كبدة فراخ مطبوخة', None, None),
 (r'^Beef, ground, 85% lean meat / 15% fat, patty, cooked, broiled', 'لحم مفروم مشوي', None, None),
 (r'^Beef, ground, 85% lean meat / 15% fat, raw', 'لحم مفروم نيء', None, None),
 (r'^Beef, chuck, .*braised', 'لحم بقري مطبوخ', None, None),
 (r'^Beef, round, .*cooked, roasted', 'لحم بقري مشوي', None, None),
 (r'^Lamb, cubed for stew or kabob .*cooked, braised', 'لحم ضاني مطبوخ', None, None),
 (r'^Game meat, goat, cooked, roasted', 'لحم ماعز مشوي', None, None),
 (r'^Fish, tilapia, cooked, dry heat', 'سمك بلطي مطبوخ', None, None),
 (r'^Fish, mullet, striped, cooked, dry heat', 'سمك بوري مطبوخ', None, None),
 (r'^Fish, mackerel, Atlantic, cooked, dry heat', 'سمك ماكريل مطبوخ', None, None),
 (r'^Fish, sardine, Atlantic, canned in oil', 'سردين معلب', None, None),
 (r'^Fish, tuna, light, canned in water, drained solids', 'تونة معلبة بالماء', None, None),
 (r'^Fish, salmon, Atlantic, farmed, cooked, dry heat', 'سلمون مطبوخ', None, None),
 (r'^Fish, catfish, channel, farmed, cooked, dry heat', 'سمك قرموط مطبوخ', None, None),
 (r'^Fish, cod, Atlantic, cooked, dry heat', 'كود مطبوخ', None, None),
 (r'^Crustaceans, shrimp, cooked$', 'جمبري مطبوخ', None, None),
 (r'^Mollusks, squid, mixed species, raw', 'سبيط (كاليماري) نيء', None, None),
 (r'^Fish, roe, mixed species, cooked, dry heat', 'بطارخ مطبوخة', None, None),
 (r'^Egg, whole, cooked, hard-boiled', 'بيض مسلوق', None, None),
 (r'^Egg, whole, raw, fresh', 'بيض نيء', None, None),
 (r'^Egg, white, raw, fresh', 'بياض بيض', None, None),
 (r'^Egg, yolk, raw, fresh', 'صفار بيض', None, None),
 # dairy
 (r'^Milk, whole, 3.25% milkfat, with added vitamin D', 'لبن كامل الدسم', None, None),
 (r'^Milk, lowfat, fluid, 1% milkfat, with added vitamin A and vitamin D$', 'لبن قليل الدسم', None, None),
 (r'^Milk, nonfat, fluid, with added vitamin A and vitamin D', 'لبن خالي الدسم', None, 'protein fortified'),
 (r'^Yogurt, plain, whole milk', 'زبادي كامل الدسم', None, None),
 (r'^Yogurt, plain, low fat', 'زبادي قليل الدسم', None, None),
 (r'^Cheese, feta', 'جبنة فيتا', None, None),
 (r'^Cheese, cottage, creamed, large or small curd', 'جبنة قريش', None, None),
 (r'^Cheese, ricotta, whole milk', 'جبنة ريكوتا', None, None),
 (r'^Cheese, cheddar', 'جبنة شيدر', None, None),
 (r'^Cheese, mozzarella, low moisture, part-skim$', 'جبنة موتزاريلا', None, None),
 (r'^Cheese, parmesan, grated', 'جبنة بارميزان', None, None),
 (r'^Cheese, swiss$', 'جبنة سويسري', None, None),
 (r'^Butter, salted', 'زبدة', None, None),
 (r'^Butter, Clarified butter \(ghee\)', 'سمنة بلدي', None, None),
 (r'^Cream, fluid, heavy whipping', 'كريمة طبخ', None, None),
 # fats, nuts, sweets, drinks
 (r'^Oil, olive, salad or cooking', 'زيت زيتون', None, None),
 (r'^Oil, corn, industrial and retail', 'زيت ذرة', None, None),
 (r'^Oil, sunflower, linoleic \(less than 60%\)', 'زيت عباد الشمس', None, None),
 (r'^Seeds, sesame butter, tahini, from roasted and toasted kernels', 'طحينة', None, None),
 (r'^Seeds, sesame seeds, whole, dried', 'سمسم', None, None),
 (r'^Nuts, almonds$', 'لوز', None, None),
 (r'^Nuts, cashew nuts, dry roasted, without salt added', 'كاجو', None, None),
 (r'^Nuts, pistachio nuts, dry roasted, without salt added', 'فستق', None, None),
 (r'^Nuts, walnuts, english', 'عين جمل', None, None),
 (r'^Peanuts, all types, dry-roasted, without salt', 'فول سوداني', None, None),
 (r'^Seeds, sunflower seed kernels, dried', 'لب عباد الشمس', None, None),
 (r'^Seeds, pumpkin and squash seed kernels, dried', 'لب أبيض', None, None),
 (r'^Honey$', 'عسل نحل', None, None),
 (r'^Sugars, granulated', 'سكر', None, None),
 (r'^Molasses', 'عسل أسود', None, None),
 (r'^Candies, halavah, plain', 'حلاوة طحينية', None, None),
 (r'^Chocolate, dark, 60-69% cacao solids', 'شوكولاتة دارك', None, None),
 (r'^Beverages, tea, black, brewed, prepared with tap water', 'شاي', None, None),
 (r'^Beverages, coffee, brewed, prepared with tap water$', 'قهوة', None, None),
 (r'^Beverages, carbonated, cola, regular', 'كولا', None, None),
 (r'^Grape leaves, canned', 'ورق عنب معلب', None, None),
 (r'^Olives, ripe, canned', 'زيتون أسود', None, 'jumbo'),
 # extra everyday items
 (r'^Beef, variety meats and by-products, liver, cooked, braised', 'كبدة بقري مطبوخة', None, None),
 (r'^Snacks, popcorn, air-popped$', 'فشار', None, None),
 (r'^Snacks, potato chips, plain, salted', 'شيبسي', None, None),
 (r'^Water, bottled, generic', 'مياه معدنية', None, None),
 (r'^Milk, dry, nonfat, regular, with added vitamin A and vitamin D', 'لبن بودرة خالي الدسم', None, None),
 (r'^Milk, dry, whole, with added vitamin D', 'لبن بودرة كامل الدسم', None, None),
 (r'^Beverages, coffee, instant, regular, prepared with water', 'قهوة سريعة التحضير', None, None),
 (r'^Yogurt, plain, skim milk', 'زبادي خالي الدسم', None, None),
 (r'^Chicken, broilers or fryers, thigh, meat and skin, cooked, roasted', 'فخدة فراخ بالجلد مشوية', None, None),
 (r'^Fish, anchovy, european, canned in oil', 'أنشوجة معنية', None, None),
 (r'^Cheese, cream$', 'جبنة كريمي', None, None),
 (r'^Cheese, gouda', 'جبنة جودة', None, None),
]

NUTRIENTS = {'1008': 'kcal', '1003': 'protein', '1005': 'carbs', '1004': 'fat',
             '1079': 'fibre', '2000': 'sugar'}
SKIP_CATEGORIES = {'Baby Foods', 'Spices and Herbs', 'Alcoholic Beverages'}
SKIP_NAME = re.compile(r'NS as to|NFS|babyfood|infant formula|DO NOT USE|USDA Commodity|, NS', re.I)


def load():
    cat = {r['id']: r['description'] for r in csv.DictReader(open(f'{SRC}/food_category.csv'))}
    foods = {}
    for r in csv.DictReader(open(f'{SRC}/food.csv')):
        foods[r['fdc_id']] = {'name': r['description'], 'cat': cat.get(r['food_category_id'], '')}
    vals = {}
    for r in csv.DictReader(open(f'{SRC}/food_nutrient.csv')):
        key = NUTRIENTS.get(r['nutrient_id'])
        if not key:
            continue
        try:
            vals.setdefault(r['fdc_id'], {})[key] = float(r['amount'])
        except ValueError:
            continue
    kept = {}
    for fid, v in vals.items():
        if not all(k in v for k in ('kcal', 'protein', 'carbs', 'fat')):
            continue
        f = {**foods[fid], **v}
        if f['cat'] in SKIP_CATEGORIES or SKIP_NAME.search(f['name']) or len(f['name']) > 110:
            continue
        kept[fid] = f
    return kept


def arabic_names(names):
    out = {}
    for rx, label, prefer, avoid in AR:
        pattern = re.compile(rx)
        cands = [n for n in names if pattern.search(n) and not (avoid and avoid in n)]
        if not cands:
            raise SystemExit(f'no food matches {rx!r}; the source changed, fix the mapping')
        cands.sort(key=(lambda n: (prefer not in n, n)) if prefer else None)
        out.setdefault(cands[0], label)
    return out


def rows():
    kept = load()
    by_name = {f['name']: f for f in kept.values()}
    ar = arabic_names(sorted(by_name))
    seen = set()
    out = []
    for name in sorted(by_name, key=str.lower):
        if name.lower() in seen:
            continue
        seen.add(name.lower())
        f = by_name[name]
        row = {'name': name, 'name_ar': ar.get(name)}
        for key, col in (('kcal', 'kcal'), ('protein', 'protein_g'), ('carbs', 'carbs_g'),
                         ('fat', 'fat_g'), ('fibre', 'fibre_g'), ('sugar', 'sugar_g')):
            row[col] = None if f.get(key) is None else round(float(f[key]), 1)
        out.append(row)
    return out


SQL_HEAD = open(__file__.replace('build_food_catalogue.py', 'food_catalogue.head.sql')).read() if False else None

HEAD = """-- Food catalogue seed: {n:,} common foods, per 100 g.
-- ============================================================
-- Generated by seeds/build_food_catalogue.py - do not hand-edit.
-- Source: USDA FoodData Central, SR Legacy (2018-04), public domain.
--   https://fdc.nal.usda.gov/fdc-datasets/FoodData_Central_sr_legacy_food_csv_2018-04.zip
-- Only rows carrying all four macros are kept; baby foods, spices and herbs,
-- alcoholic drinks and the "NS as to / NFS" placeholders are dropped, as are
-- names over 110 characters. Values are the source's own per-100 g figures,
-- rounded to one decimal. name_ar translates the source description for the
-- everyday foods an Egyptian client searches for; it never invents a food.
--
-- Idempotent: a food whose lower-cased name is already there is left alone, so
-- re-running never duplicates and never overwrites a manual edit.
-- Run with `npm run seed` (see src/seed.ts).

with src as (
  select * from jsonb_to_recordset($foodseed$
"""

TAIL = """
$foodseed$::jsonb) as x(
    name text, name_ar text, kcal numeric, protein_g numeric, carbs_g numeric,
    fat_g numeric, fibre_g numeric, sugar_g numeric
  )
)
insert into api.foods (name, name_ar, kcal, protein_g, carbs_g, fat_g, fibre_g, sugar_g, source)
select s.name, s.name_ar, s.kcal, s.protein_g, s.carbs_g, s.fat_g, s.fibre_g, s.sugar_g,
       'USDA FoodData Central SR Legacy (2018-04)'
  from src s
  left join api.foods f on lower(f.name) = lower(s.name)
 where f.id is null;
"""


def main():
    data = rows()
    payload = json.dumps(data, ensure_ascii=False, separators=(',', ':'))
    if '$foodseed$' in payload:
        raise SystemExit('a food name collides with the dollar-quote tag')
    sys.stdout.write(HEAD.format(n=len(data)) + payload + TAIL)


if __name__ == '__main__':
    main()
