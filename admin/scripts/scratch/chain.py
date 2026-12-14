"""The SQL chain, in the order the owner runs it, plus the scaffolding a scratch
cluster needs. Shared by the journey and demo harnesses."""
import pathlib
import subprocess

import pgserver

ROOT = pathlib.Path(__file__).resolve().parents[2]
REPO = pathlib.Path("/tmp/repo-sql/supabase")
SOCKET_DIR = "/tmp/pgdata"

CHAIN = [
    ("schema.sql", REPO / "schema.sql"),
    ("12-catalogue-ar.sql", REPO / "12-catalogue-ar.sql"),
    ("13-meals.sql", REPO / "13-meals.sql"),
    ("14-exercise-media.sql", REPO / "14-exercise-media.sql"),
    ("15-fix-signup-role.sql", REPO / "15-fix-signup-role.sql"),
    ("16-coach-applications.sql", REPO / "16-coach-applications.sql"),
    ("17-client-goal-profiles.sql", REPO / "17-client-goal-profiles.sql"),
    ("18-delta-goal-profile-and-met.sql", REPO / "18-delta-goal-profile-and-met.sql"),
    ("19-admin-console.sql", ROOT / "supabase" / "19-admin-console.sql"),
    ("19-form-check-clips.sql", REPO / "19-form-check-clips.sql"),
    ("20-subscription-receipts.sql", REPO / "20-subscription-receipts.sql"),
    ("21-receipt-admin-read.sql", ROOT / "supabase" / "21-receipt-admin-read.sql"),
    ("23-admin-people.sql", ROOT / "supabase" / "23-admin-people.sql"),
    ("24-notifications.sql", ROOT / "supabase" / "24-notifications.sql"),
]

# The real Supabase auth.users shape, as far as these files touch it.
SHIM = """
create schema if not exists auth;
create schema if not exists storage;
do $$ begin
  if not exists (select 1 from pg_roles where rolname='anon') then create role anon nologin; end if;
  if not exists (select 1 from pg_roles where rolname='authenticated') then create role authenticated nologin; end if;
  if not exists (select 1 from pg_roles where rolname='service_role') then create role service_role nologin; end if;
end $$;
grant usage on schema auth, storage, public to anon, authenticated;
create table if not exists auth.users (
  instance_id uuid, id uuid primary key, aud text, role text, email text,
  encrypted_password text, email_confirmed_at timestamptz,
  created_at timestamptz default now(), updated_at timestamptz default now(),
  raw_app_meta_data jsonb, raw_user_meta_data jsonb,
  confirmation_token text, recovery_token text, email_change text, email_change_token_new text,
  phone text, banned_until timestamptz);
create or replace function auth.uid() returns uuid language sql stable as $$
  select nullif(current_setting('request.jwt.claim.sub', true), '')::uuid; $$;
create or replace function auth.role() returns text language sql stable as $$
  select coalesce(nullif(current_setting('request.jwt.claim.role', true), ''), 'anon'); $$;
create table if not exists storage.buckets (id text primary key, name text not null,
  public boolean not null default false, file_size_limit bigint, allowed_mime_types text[]);
create table if not exists storage.objects (id uuid primary key default gen_random_uuid(),
  bucket_id text, name text, owner uuid, metadata jsonb);
create or replace function storage.foldername(p text) returns text[] language sql immutable as $$
  select (string_to_array(p, '/'))[1:array_length(string_to_array(p, '/'), 1) - 1]; $$;
alter table storage.objects enable row level security;
grant all on storage.objects to anon, authenticated;
grant select on storage.buckets to anon, authenticated;
"""


def psql(sql=None, db="scratch", stop=True, f=None):
    args = ["psql", "-h", SOCKET_DIR, "-U", "postgres", "-d", db, "-X", "-q", "-t", "-A", "-F", "|"]
    if stop:
        args[1:1] = ["-v", "ON_ERROR_STOP=1"]
    if f:
        args += ["-f", str(f)]
        stdin = None
    else:
        args += ["-f", "-"]
        stdin = sql
    r = subprocess.run(args, input=stdin, capture_output=True, text=True)
    return r.returncode, (r.stdout + r.stderr).strip()


def build(db):
    """Fresh database with the whole chain applied. Returns a list of (name, ok, error)."""
    pgserver.get_server(SOCKET_DIR)
    psql("drop database if exists %s;" % db, db="postgres", stop=False)
    psql("create database %s;" % db, db="postgres")
    results = [("auth and storage scaffolding", psql(SHIM, db=db)[0] == 0, "")]
    for name, path in CHAIN:
        if name == "schema.sql":
            lines = path.read_text().splitlines()
            ddl = "\n".join(l for l in (lines[:1051] + lines[1209:])
                            if not l.strip().lower().startswith("create extension"))
            tmp = pathlib.Path("/tmp/scratch-schema-%s.sql" % db)
            tmp.write_text(ddl)
            code, out = psql(f=tmp, db=db)
        else:
            code, out = psql(f=path, db=db)
        results.append((name, code == 0, "" if code == 0 else out[-400:]))
    return results
