-- Columns production has and the migrations did not.
--
-- A database built from these migrations answered `GET /api/v1/client/home`
-- with a 500: `column w.name_ar does not exist`. The column exists in
-- production because it was added by hand, and the migration that should have
-- carried it was never written. Comparing the two schemas column by column
-- found five of them, and this is the repair: additive, idempotent, and safe to
-- run on production where they are already there.

alter table api.workouts            add column if not exists name_ar    text;
alter table api.training_programs   add column if not exists title_ar   text;
alter table api.program_days        add column if not exists label_ar   text;
alter table api.nutrition_plans     add column if not exists client_edited_at timestamptz;
alter table api.nutrition_plan_items add column if not exists replaced_at     timestamptz;
