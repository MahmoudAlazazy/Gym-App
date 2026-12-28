-- The ready-made programs a client can browse.
--
-- These are not a coach's plan: api.training_programs is one coach's work for
-- one client (coach_id NOT NULL) and carries no level or equipment, so a
-- template flag there would mean coach-owned rows that are not anyone's plan.
-- This is its own catalogue, like the exercise catalogue: reference data the
-- club publishes, read by everyone, written by nobody from the app.
--
-- The 26 rows are the programs in his reference screens, in his order. Level
-- and equipment are only filled where the reference states them: the two 5x5
-- programs and the two PHUL programs carry what the screens show and nothing
-- invented, so Madcow 5x5 has neither and is found by no level filter.
--
-- The muscle chips on each card are derived from the split: a full-body program
-- trains the whole body, a split trains chest, back and legs. That mapping is
-- ours, not the reference's.

create table if not exists api.program_catalogue (
  id            text primary key,
  slug          text not null unique,
  title         text not null,
  split         text not null,
  level         text,
  equipment     text,
  routine_count int  not null check (routine_count > 0),
  muscles       text[] not null default '{}',
  goal          text,
  weeks         int,
  sort_order    int  not null,
  is_visible    boolean not null default true,
  created_at    timestamptz not null default now()
);

do $$
begin
  if not exists (
    select 1 from pg_constraint
     where conname = 'program_catalogue_level_check'
       and conrelid = 'api.program_catalogue'::regclass
  ) then
    alter table api.program_catalogue
      add constraint program_catalogue_level_check
      check (level is null or level in ('beginner', 'intermediate', 'advanced'));
  end if;
  if not exists (
    select 1 from pg_constraint
     where conname = 'program_catalogue_equipment_check'
       and conrelid = 'api.program_catalogue'::regclass
  ) then
    alter table api.program_catalogue
      add constraint program_catalogue_equipment_check
      check (equipment is null or equipment in ('gym', 'dumbbell', 'none'));
  end if;
end
$$;

create index if not exists program_catalogue_visible_idx
  on api.program_catalogue (is_visible, sort_order);
create index if not exists program_catalogue_level_idx
  on api.program_catalogue (level);
create index if not exists program_catalogue_equipment_idx
  on api.program_catalogue (equipment);

insert into api.program_catalogue
  (id, slug, title, split, level, equipment, routine_count, muscles, sort_order)
values
  ('p01', 'beginner-ppl-gym',              'Beginner Push/Pull/Legs (Gym Equipment)',   'Push/Pull/Legs', 'beginner',     'gym',      3, '{chest,back,upper legs}', 1),
  ('p02', 'intermediate-full-body-gym',    'Intermediate Full-Body (Gym Equipment)',    'Full-Body',      'intermediate', 'gym',      3, '{full body}',             2),
  ('p03', 'intermediate-ppl-gym',          'Intermediate Push/Pull/Legs (Gym Equipment)','Push/Pull/Legs','intermediate', 'gym',      3, '{chest,back,upper legs}', 3),
  ('p04', 'beginner-full-body-none',       'Beginner Full-Body (Equipment-Free)',       'Full-Body',      'beginner',     'none',     3, '{full body}',             4),
  ('p05', 'beginner-full-body-dumbbell',   'Beginner Full-Body (Dumbbells)',            'Full-Body',      'beginner',     'dumbbell', 3, '{full body}',             5),
  ('p06', 'beginner-upper-lower-dumbbell', 'Beginner Upper/Lower (Dumbbells)',          'Upper/Lower',    'beginner',     'dumbbell', 2, '{chest,back,upper legs}', 6),
  ('p07', 'beginner-ppl-dumbbell',         'Beginner Push/Pull/Legs (Dumbbells)',       'Push/Pull/Legs', 'beginner',     'dumbbell', 3, '{chest,back,upper legs}', 7),
  ('p08', 'beginner-full-body-gym',        'Beginner Full-Body (Gym Equipment)',        'Full-Body',      'beginner',     'gym',      3, '{full body}',             8),
  ('p09', 'beginner-upper-lower-gym',      'Beginner Upper/Lower (Gym Equipment)',      'Upper/Lower',    'beginner',     'gym',      2, '{chest,back,upper legs}', 9),
  ('p10', 'beginner-5x5',                  'Beginner 5x5',                              '5×5',            'beginner',     null,       2, '{full body}',            10),
  ('p11', 'intermediate-full-body-none',   'Intermediate Full-Body (Equipment-Free)',   'Full-Body',      'intermediate', 'none',     3, '{full body}',            11),
  ('p12', 'intermediate-ppl-none',         'Intermediate Push/Pull/Legs (Equipment-Free)','Push/Pull/Legs','intermediate','none',     3, '{chest,back,upper legs}',12),
  ('p13', 'intermediate-full-body-dumbbell','Intermediate Full-Body (Dumbbells)',       'Full-Body',      'intermediate', 'dumbbell', 3, '{full body}',            13),
  ('p14', 'intermediate-upper-lower-dumbbell','Intermediate Upper/Lower (Dumbbells)',   'Upper/Lower',    'intermediate', 'dumbbell', 4, '{chest,back,upper legs}',14),
  ('p15', 'intermediate-ppl-dumbbell',     'Intermediate Push/Pull/Legs (Dumbbells)',   'Push/Pull/Legs', 'intermediate', 'dumbbell', 3, '{chest,back,upper legs}',15),
  ('p16', 'intermediate-upper-lower-gym',  'Intermediate Upper/Lower (Gym Equipment)',  'Upper/Lower',    'intermediate', 'gym',      4, '{chest,back,upper legs}',16),
  ('p17', '4-day-phul-gym',                '4-Day PHUL (Gym Equipment)',                'PHUL',           null,           'gym',      4, '{chest,back,upper legs}',17),
  ('p18', 'madcow-5x5',                    'Madcow 5x5',                                'Madcow 5×5',     null,           null,       3, '{full body}',            18),
  ('p19', 'advanced-full-body-none',       'Advanced Full-Body (Equipment-Free)',       'Full-Body',      'advanced',     'none',     3, '{full body}',            19),
  ('p20', 'advanced-full-body-dumbbell',   'Advanced Full-Body (Dumbbells)',            'Full-Body',      'advanced',     'dumbbell', 4, '{full body}',            20),
  ('p21', 'advanced-upper-lower-dumbbell', 'Advanced Upper/Lower (Dumbbells)',          'Upper/Lower',    'advanced',     'dumbbell', 6, '{chest,back,upper legs}',21),
  ('p22', 'advanced-ppl-dumbbell',         'Advanced Push/Pull/Legs (Dumbbells)',       'Push/Pull/Legs', 'advanced',     'dumbbell', 6, '{chest,back,upper legs}',22),
  ('p23', 'advanced-full-body-gym',        'Advanced Full-Body (Gym Equipment)',        'Full-Body',      'advanced',     'gym',      5, '{full body}',            23),
  ('p24', 'advanced-ppl-gym',              'Advanced Push/Pull/Legs (Gym Equipment)',   'Push/Pull/Legs', 'advanced',     'gym',      6, '{chest,back,upper legs}',24),
  ('p25', 'advanced-upper-lower-gym',      'Advanced Upper/Lower (Gym Equipment)',      'Upper/Lower',    'advanced',     'gym',      6, '{chest,back,upper legs}',25),
  ('p26', '6-day-phul-gym',                '6-Day PHUL (Gym Equipment)',                'PHUL',           null,           'gym',      6, '{chest,back,upper legs}',26)
on conflict (id) do update set
  slug          = excluded.slug,
  title         = excluded.title,
  split         = excluded.split,
  level         = excluded.level,
  equipment     = excluded.equipment,
  routine_count = excluded.routine_count,
  muscles       = excluded.muscles,
  sort_order    = excluded.sort_order;
