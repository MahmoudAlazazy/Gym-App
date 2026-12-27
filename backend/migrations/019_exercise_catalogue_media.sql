-- The FIT CLUB catalogue: Arabic text, media from our own storage, and a
-- variant flag so the alternate demos are their own rows rather than hidden
-- behind a parent.
--
-- The set that was in the table before this migration keeps its rows; it just
-- stops being shown (is_visible = false), so nothing is deleted.

alter table api.exercise_catalogue
  add column if not exists source_id            text,
  add column if not exists name_ar              text,
  add column if not exists description_ar       text,
  add column if not exists instructions_ar      text[] not null default '{}',
  add column if not exists secondary_muscles_ar text[] not null default '{}',
  add column if not exists category_ar          text,
  add column if not exists media_clip_path      text,
  add column if not exists muscle_map           jsonb,
  add column if not exists variant_of           text,
  add column if not exists is_variant           boolean not null default false,
  add column if not exists is_visible           boolean not null default true;

-- Everything that was already there is the old catalogue.
update api.exercise_catalogue set is_visible = false where source_id is null;

create unique index if not exists exercise_catalogue_source_id_key
  on api.exercise_catalogue (source_id) where source_id is not null;

create index if not exists exercise_catalogue_visible_idx
  on api.exercise_catalogue (is_visible, name);

-- The filter vocabulary, with the Arabic label for each key, so both apps can
-- draw Arabic filters without carrying their own copy of the words.
create table if not exists api.exercise_taxonomy (
  kind      text not null,
  key       text not null,
  label_ar  text not null,
  position  int  not null default 0,
  primary key (kind, key)
);
