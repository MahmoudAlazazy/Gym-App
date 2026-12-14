-- The coach app's application form sends more than specialty + a message:
-- personal details, chips of specialities, years, certifications and the
-- uploaded certificate. Store exactly what the form collects.
alter table api.coach_applications
  add column if not exists full_name       text,
  add column if not exists email           text,
  add column if not exists phone           text,
  add column if not exists date_of_birth   date,
  add column if not exists country         text,
  add column if not exists specialities    text[] not null default '{}',
  add column if not exists years_experience int check (years_experience >= 0),
  add column if not exists certifications  text,
  add column if not exists bio             text,
  add column if not exists verification_url text;

alter table api.coaches
  add column if not exists specialities text[] not null default '{}',
  add column if not exists certifications text,
  add column if not exists date_of_birth date,
  add column if not exists country text;

create index if not exists coach_applications_coach_idx on api.coach_applications(coach_id);
