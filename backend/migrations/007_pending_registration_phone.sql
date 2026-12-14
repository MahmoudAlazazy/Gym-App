-- The live database was created by an earlier version of 001_init.sql, which declared
-- pending_registrations without a phone column. The migration runner records the files it has
-- applied and skips them, so adding the column to 001 is not enough: databases built from the
-- old file keep the old shape. This migration closes that gap. It is idempotent and a no-op on a
-- database created from today's 001.
alter table api.pending_registrations add column if not exists phone text;
