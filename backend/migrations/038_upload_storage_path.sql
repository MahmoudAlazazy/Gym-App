-- A file is a reference, not a column.
--
-- New uploads go to Supabase Storage and the row keeps the object path. `data`
-- stays as it is - not dropped, not made nullable - because every row uploaded
-- before this holds its bytes there and those rows keep working untouched. A
-- new row carries an empty bytea and a path.
--
-- Additive only: one nullable column, no rewrite of any existing row.

alter table api.uploads add column if not exists storage_path text;
