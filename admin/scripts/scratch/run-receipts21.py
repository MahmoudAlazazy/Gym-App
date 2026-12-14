"""Tests 21-receipt-admin-read.sql against the real 20-subscription-receipts.sql,
on a scratch PostgreSQL 16 built from the repo's own schema.sql plus 16, 18 and 19.

    python3 scripts/scratch/run-receipts21.py [/downloads/20-subscription-receipts.sql]

Never touches the real project.
"""
import pathlib
import subprocess
import sys

import pgserver

ROOT = pathlib.Path(__file__).resolve().parents[2]
REPO = ROOT.parent / "Gym-App" / "supabase"
DELTA = ROOT / "supabase" / "21-receipt-admin-read.sql"
REAL20 = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else pathlib.Path("/downloads/20-subscription-receipts-b3a3797f.sql")
SOCKET_DIR = "/tmp/pgdata"

ADMIN = "00000000-0000-0000-0000-0000000000a1"
CLIENT = "00000000-0000-0000-0000-0000000000d1"
CLIENT2 = "00000000-0000-0000-0000-0000000000d2"
COACH = "00000000-0000-0000-0000-0000000000c1"
PLAN = "00000000-0000-0000-0000-0000000000f1"
SUB = "00000000-0000-0000-0000-0000000000e1"
SUB2 = "00000000-0000-0000-0000-0000000000e2"

failures = []

SHIM = """
create schema if not exists auth;
create schema if not exists storage;
do $$ begin
  if not exists (select 1 from pg_roles where rolname='anon') then create role anon nologin; end if;
  if not exists (select 1 from pg_roles where rolname='authenticated') then create role authenticated nologin; end if;
  if not exists (select 1 from pg_roles where rolname='service_role') then create role service_role nologin; end if;
end $$;
grant usage on schema auth, storage, public to anon, authenticated;
create table if not exists auth.users (id uuid primary key, email text, phone text, raw_user_meta_data jsonb);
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

SEED = f"""
insert into auth.users (id, email) values
  ('{ADMIN}', 'admin@example.com'), ('{CLIENT}', 'client@example.com'),
  ('{CLIENT2}', 'client2@example.com'), ('{COACH}', 'coach@example.com')
on conflict do nothing;
insert into public.profiles (id, role, full_name) values
  ('{ADMIN}', 'admin', 'Platform Admin'), ('{CLIENT}', 'client', 'Client One'),
  ('{CLIENT2}', 'client', 'Client Two'), ('{COACH}', 'coach', 'Coach One')
on conflict (id) do update set role = excluded.role, full_name = excluded.full_name;
insert into public.coaches (id, display_name, is_listed) values ('{COACH}', 'Coach One', true)
on conflict (id) do nothing;
insert into public.plans (id, coach_id, name, price_cents, currency, interval_months)
values ('{PLAN}', '{COACH}', 'Monthly', 80000, 'EGP', 1) on conflict (id) do nothing;
"""

SEED_RECEIPT = f"""
insert into public.subscriptions (id, client_id, coach_id, plan_id, status, receipt_path, receipt_uploaded_at)
values ('{SUB}', '{CLIENT}', '{COACH}', '{PLAN}', 'pending', '{CLIENT}/receipt.jpg', now() - interval '2 hours')
on conflict (id) do nothing;
insert into storage.objects (bucket_id, name, owner)
values ('receipts', '{CLIENT}/receipt.jpg', '{CLIENT}') on conflict do nothing;
"""


def psql(sql=None, db="r21", stop=True, f=None):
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


def check(label, ok, detail=""):
    print(f"{'PASS' if ok else 'FAIL'}  {label}" + (f"  |  {detail}" if detail else ""))
    if not ok:
        failures.append((label, detail))


def one(sql, db="r21"):
    return psql(sql, db=db)[1]


def as_role(role, uid, sql, db="r21"):
    return psql(
        f"""
        begin;
        set local role {role};
        set local request.jwt.claim.sub = '{uid}';
        set local request.jwt.claim.role = '{role}';
        {sql}
        commit;
        """,
        db=db,
    )


def admin_reads(db="r21"):
    return one(
        """select count(*) from pg_policies
            where schemaname='storage' and tablename='objects' and cmd='SELECT'
              and coalesce(qual,'') ilike '%receipts%' and coalesce(qual,'') ilike '%admin%';""",
        db=db,
    )


def build(db, with_20=True):
    psql("drop database if exists %s;" % db, db="postgres", stop=False)
    psql("create database %s;" % db, db="postgres")
    psql(SHIM, db=db)
    lines = (REPO / "schema.sql").read_text().splitlines()
    ddl = "\n".join(l for l in (lines[:1051] + lines[1209:]) if not l.strip().lower().startswith("create extension"))
    tmp = pathlib.Path("/tmp/scratch-schema-ddl.sql")
    tmp.write_text(ddl)
    files = [tmp, REPO / "16-coach-applications.sql",
             REPO / "18-delta-goal-profile-and-met.sql",
             ROOT / "supabase" / "19-admin-console.sql"]
    if with_20:
        files.append(REAL20)
    for path in files:
        code, out = psql(f=path, db=db)
        if code != 0:
            return False, f"{path.name}: {out[-500:]}"
    code, out = psql(SEED, db=db)
    if code != 0:
        return False, out[-400:]
    if with_20:
        code, out = psql(SEED_RECEIPT, db=db)
        if code != 0:
            return False, out[-400:]
    return True, ""


def main():
    pgserver.get_server(SOCKET_DIR)
    if not REAL20.exists():
        print(f"missing {REAL20}", file=sys.stderr)
        return 2
    print(f"file 20 under test: {REAL20.name}")

    # ---- A: 21 before 20 ---------------------------------------------------
    ok, why = build("r21_no20", with_20=False)
    check("the base project builds (schema.sql, 16, 18, 19)", ok, why)
    code, out = psql(f=DELTA, db="r21_no20")
    check("21 refuses to run before 20 has run",
          code != 0 and "Run 20-subscription-receipts.sql first" in out, (out.splitlines()[0] if out else ""))

    # ---- B: schema + 16 + 18 + 19 + the real 20, then 21 ------------------
    ok, why = build("r21")
    check("schema.sql + 16 + 18 + 19 + the real 20 all run clean", ok, why)

    policies_before = admin_reads()
    check("20 already grants an admin read on the receipts bucket", policies_before == "1",
          one("select coalesce(string_agg(policyname, ', '), 'none') from pg_policies "
              "where schemaname='storage' and tablename='objects' and policyname like 'receipts%';"))
    check("20 defines no is_admin overload, so 19's stays the only one",
          one("select count(*) from pg_proc p join pg_namespace n on n.oid=p.pronamespace "
              "where n.nspname='public' and p.proname='is_admin';") == "1",
          one("select string_agg(p.oid::regprocedure::text, ', ') from pg_proc p join pg_namespace n on n.oid=p.pronamespace "
              "where n.nspname='public' and p.proname='is_admin';"))

    code, out = psql(f=DELTA)
    check("21 runs clean on top of the real 20", code == 0, "" if code == 0 else out[-700:])
    check("21 added no second admin read policy", admin_reads() == policies_before == "1", admin_reads())

    code, out = psql(f=DELTA)
    check("21 runs clean a second time", code == 0, "" if code == 0 else out[-700:])
    check("still one admin read policy after the second run", admin_reads() == "1", admin_reads())

    # ---- the queue and the decision ---------------------------------------
    queue = as_role("authenticated", ADMIN,
                    "select count(*) from public.subscriptions where status='pending' and receipt_path is not null;")
    check("the queue sees the pending subscription with a receipt path",
          queue[1].strip().splitlines()[-1:] == ["1"], queue[1])

    admin_objects = as_role("authenticated", ADMIN,
                            "select count(*) from storage.objects where bucket_id='receipts';")
    check("an admin can read the receipt object", admin_objects[1].strip().splitlines()[-1:] == ["1"], admin_objects[1])

    other = as_role("authenticated", CLIENT2, "select count(*) from storage.objects where bucket_id='receipts';")
    check("another client cannot", other[1].strip().splitlines()[-1:] == ["0"], other[1])

    refused = as_role("authenticated", CLIENT,
                      f"select public.review_subscription('{SUB}', '{CLIENT}', 'active', null);")
    check("a client cannot review", refused[0] != 0, (refused[1].splitlines()[0] if refused[1] else ""))

    approved = as_role("authenticated", ADMIN,
                       f"select public.review_subscription('{SUB}', '{ADMIN}', 'active', 'seen in the bank');")
    check("an admin approves", approved[0] == 0 and ",active," in approved[1].replace(" ", ""), approved[1][:120])

    row = one(f"""select status||' | reviewer '||coalesce(reviewed_by::text,'none')
                        ||' | note '||coalesce(review_note,'none')
                        ||' | period ends '||coalesce(current_period_end::text,'none')
                   from public.subscriptions where id='{SUB}';""")
    check("the decision is recorded and the period filled", row.startswith(f"active | reviewer {ADMIN}") and "period ends none" not in row, row)

    wrong_reviewer = as_role("authenticated", ADMIN,
                             f"select public.review_subscription('{SUB}', '{CLIENT}', 'active', null);")
    check("an admin cannot review as somebody else", wrong_reviewer[0] != 0,
          (wrong_reviewer[1].splitlines()[0] if wrong_reviewer[1] else ""))

    payments = one(f"select count(*) from public.payments where subscription_id='{SUB}';")
    check("exactly one payments row, written by 20 and not by 21", payments == "1", payments)

    # ---- the service role path, which 20 allows on purpose -----------------
    psql(f"""insert into public.subscriptions (id, client_id, coach_id, plan_id, status, receipt_path, receipt_uploaded_at)
             values ('{SUB2}', '{CLIENT2}', '{COACH}', '{PLAN}', 'pending',
                     '{CLIENT2}/receipt2.jpg', now()) on conflict (id) do nothing;""")
    service = psql(
        f"""
        begin;
        set local role service_role;
        set local request.jwt.claim.role = 'service_role';
        select public.review_subscription('{SUB2}', '{ADMIN}', 'active', 'approved by a server job');
        commit;
        """
    )
    check("the service role is let through with an explicit reviewer", service[0] == 0,
          (service[1].splitlines()[0] if service[1] else ""))
    check("and reviewed_by is the reviewer it was given, not null",
          one(f"select coalesce(reviewed_by::text,'none') from public.subscriptions where id='{SUB2}';") == ADMIN,
          one(f"select status||' '||coalesce(reviewed_by::text,'none') from public.subscriptions where id='{SUB2}';"))

    # ---- C: the fallback, when 20's admin read is not there ----------------
    ok, why = build("r21_fallback")
    check("the project builds again for the fallback case", ok, why)
    psql("drop policy receipts_read_reviewer on storage.objects;", db="r21_fallback")
    check("with 20's admin read removed, there is no admin read left", admin_reads("r21_fallback") == "0",
          admin_reads("r21_fallback"))
    code, out = psql(f=DELTA, db="r21_fallback")
    check("21 then adds one", code == 0 and admin_reads("r21_fallback") == "1",
          (out.splitlines()[0] if code else admin_reads("r21_fallback")))
    code, out = psql(f=DELTA, db="r21_fallback")
    check("and a second run still leaves exactly one", code == 0 and admin_reads("r21_fallback") == "1",
          admin_reads("r21_fallback"))

    print()
    if failures:
        print(f"{len(failures)} FAILED", file=sys.stderr)
        for label, detail in failures:
            print(f"  {label}: {detail}", file=sys.stderr)
        return 1
    print("all checks passed")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
