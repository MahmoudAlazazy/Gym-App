-- ============================================================
-- 29 - Arabic names for the seeded plans and muscles
-- Run after schema.sql (and after any of 21-28 the project already has).
--
-- schema.sql now seeds Arabic, so a fresh setup needs nothing from this file.
-- A database that already ran the old schema has the English rows, and this
-- migration renames them in place: no row is dropped, no id changes, and any
-- workout or assignment pointing at them keeps pointing at them.
--
-- Keyed on the current English value, so running it twice changes nothing the
-- second time, and a coach who has already renamed his own workout keeps his
-- name: the update only matches the exact seeded strings.
--
-- Exercise names stay English on purpose. A coach and a client in Egypt say
-- "bench press", and a translated session log reads worse, not more Arabic.
-- The plan names and the muscles they train are Arabic.
--
-- Idempotent: safe to run twice.
-- ============================================================

begin;

-- ------------------------------------------------------------
-- Plans (workouts)
-- ------------------------------------------------------------
update public.workouts set title = 'يوم دفع',
       description = 'صدر وأكتاف وترايسبس. سيب تكرار في التانك.'
 where title = 'Push Day';

update public.workouts set title = 'يوم سحب',
       description = 'ظهر وبايسبس. الأداء الصح أهم من الوزن.'
 where title = 'Pull Day';

update public.workouts set title = 'جسم كامل',
       description = 'تلات لفّات، راحة قصيرة، وفضل تتحرك.'
 where title = 'Full Body Burn';

-- ------------------------------------------------------------
-- Target muscles on the seeded exercises
-- ------------------------------------------------------------
update public.workout_exercises set target_muscle = 'صدر'          where target_muscle = 'Chest';
update public.workout_exercises set target_muscle = 'صدر أعلى'     where target_muscle = 'Upper chest';
update public.workout_exercises set target_muscle = 'أكتاف'        where target_muscle = 'Shoulders';
update public.workout_exercises set target_muscle = 'كتف جانبي'    where target_muscle = 'Side delts';
update public.workout_exercises set target_muscle = 'كتف خلفي'     where target_muscle = 'Rear delts';
update public.workout_exercises set target_muscle = 'ترايسبس'      where target_muscle = 'Triceps';
update public.workout_exercises set target_muscle = 'ظهر'          where target_muscle = 'Back';
update public.workout_exercises set target_muscle = 'وسط الظهر'    where target_muscle = 'Mid back';
update public.workout_exercises set target_muscle = 'لاتس'         where target_muscle = 'Lats';
update public.workout_exercises set target_muscle = 'بايسبس'       where target_muscle = 'Biceps';
update public.workout_exercises set target_muscle = 'أمامية الفخذ' where target_muscle = 'Quads';
update public.workout_exercises set target_muscle = 'خلفية الفخذ'  where target_muscle = 'Hamstrings';
update public.workout_exercises set target_muscle = 'جلوت'         where target_muscle = 'Glutes';
update public.workout_exercises set target_muscle = 'سمانة'        where target_muscle = 'Calves';
update public.workout_exercises set target_muscle = 'بطن'          where target_muscle = 'Core';
update public.workout_exercises set target_muscle = 'ساعد'         where target_muscle = 'Forearms';
update public.workout_exercises set target_muscle = 'ترابس'        where target_muscle = 'Traps';
update public.workout_exercises set target_muscle = 'أسفل الظهر'   where target_muscle = 'Lower back';

-- The exercise catalogue keeps its own target_muscle column, seeded from the same
-- words.
do $$
begin
  if exists (select 1 from information_schema.tables
              where table_schema = 'public' and table_name = 'exercises') then
    update public.exercises set target_muscle = 'صدر'          where target_muscle = 'Chest';
    update public.exercises set target_muscle = 'صدر أعلى'     where target_muscle = 'Upper chest';
    update public.exercises set target_muscle = 'أكتاف'        where target_muscle = 'Shoulders';
    update public.exercises set target_muscle = 'كتف جانبي'    where target_muscle = 'Side delts';
    update public.exercises set target_muscle = 'كتف خلفي'     where target_muscle = 'Rear delts';
    update public.exercises set target_muscle = 'ترايسبس'      where target_muscle = 'Triceps';
    update public.exercises set target_muscle = 'ظهر'          where target_muscle = 'Back';
    update public.exercises set target_muscle = 'وسط الظهر'    where target_muscle = 'Mid back';
    update public.exercises set target_muscle = 'لاتس'         where target_muscle = 'Lats';
    update public.exercises set target_muscle = 'بايسبس'       where target_muscle = 'Biceps';
    update public.exercises set target_muscle = 'أمامية الفخذ' where target_muscle = 'Quads';
    update public.exercises set target_muscle = 'خلفية الفخذ'  where target_muscle = 'Hamstrings';
    update public.exercises set target_muscle = 'جلوت'         where target_muscle = 'Glutes';
    update public.exercises set target_muscle = 'سمانة'        where target_muscle = 'Calves';
    update public.exercises set target_muscle = 'بطن'          where target_muscle = 'Core';
    update public.exercises set target_muscle = 'ساعد'         where target_muscle = 'Forearms';
    update public.exercises set target_muscle = 'ترابس'        where target_muscle = 'Traps';
    update public.exercises set target_muscle = 'أسفل الظهر'   where target_muscle = 'Lower back';
  end if;
end $$;

-- ------------------------------------------------------------
-- What landed.
-- ------------------------------------------------------------
select
  (select count(*) from public.workouts
    where title in ('يوم دفع','يوم سحب','جسم كامل')) as arabic_plans,
  (select count(*) from public.workout_exercises
    where target_muscle ~ '[ء-ي]') as arabic_muscles,
  (select count(*) from public.workout_exercises
    where target_muscle in ('Chest','Back','Shoulders','Triceps','Lats','Biceps')) as english_muscles_left;

commit;
