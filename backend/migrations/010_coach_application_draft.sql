-- A coach application starts as a draft.
--
-- The coach app saves each step as the coach fills it, then submits once. Until
-- now the API only knew the submitted states, so a half-filled application had
-- nowhere to live and the app would have lost it between steps. A draft is one
-- row per coach, replaced on every save, and submitting turns it into the
-- pending application.
alter table api.coach_applications
  drop constraint if exists coach_applications_status_check;

alter table api.coach_applications
  add constraint coach_applications_status_check
  check (status in ('draft', 'pending', 'approved', 'rejected'));

create unique index if not exists coach_applications_one_draft_per_coach
  on api.coach_applications (coach_id)
  where status = 'draft';
