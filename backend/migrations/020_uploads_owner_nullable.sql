-- Catalogue media belongs to nobody: the stills and clips that ship with the
-- exercise catalogue are stored in api.uploads like every other file, so the
-- apps load them from our own API, but there is no user to own them.
alter table api.uploads alter column owner_id drop not null;

comment on column api.uploads.owner_id is
  'The user who uploaded the file; null for files that ship with the catalogue.';
