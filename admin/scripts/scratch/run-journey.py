"""Runs the whole chain of SQL files in the order the owner would run them, then
acts out the product journey as the real roles against that database, and reports
pass or fail per step with the exact error.

    python3 scripts/scratch/run-journey.py

Scratch PostgreSQL 16 only. Nothing here touches the real project.
"""
import pathlib
import subprocess
import sys

import pgserver

ROOT = pathlib.Path(__file__).resolve().parents[2]
REPO = pathlib.Path("/tmp/repo-sql/supabase")
SOCKET_DIR = "/tmp/pgdata"
DB = "journey"

ADMIN = "00000000-0000-0000-0000-0000000000a1"
COACH = "00000000-0000-0000-0000-0000000000c1"
CLIENT = "00000000-0000-0000-0000-0000000000d1"
APP = "00000000-0000-0000-0000-0000000000b1"
PLAN = "00000000-0000-0000-0000-0000000000f1"
SUB = "00000000-0000-0000-0000-0000000000e1"
WORKOUT = "00000000-0000-0000-0000-0000000000a9"
EXERCISE = "00000000-0000-0000-0000-0000000000a8"
ASSIGNMENT = "00000000-0000-0000-0000-0000000000a7"

failures = []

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
]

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


def psql(sql=None, stop=True, f=None, db=DB):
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


def as_role(role, uid, sql):
    return psql(
        f"""
        begin;
        set local role {role};
        set local request.jwt.claim.sub = '{uid}';
        set local request.jwt.claim.role = '{role}';
        {sql}
        commit;
        """
    )


def check(label, ok, detail=""):
    print(f"  {'PASS' if ok else 'FAIL'}  {label}" + (f"  |  {detail}" if detail else ""))
    if not ok:
        failures.append((label, detail))


def one(sql):
    return psql(sql)[1]


def err(out):
    for line in out.splitlines():
        if "ERROR" in line or "DETAIL" in line:
            return line.strip()
    return out.splitlines()[0].strip() if out else ""


def main():
    pgserver.get_server(SOCKET_DIR)
    psql("drop database if exists %s;" % DB, db="postgres", stop=False)
    psql("create database %s;" % DB, db="postgres")

    print("\n== the chain, in the owner's order ==")
    code, out = psql(SHIM)
    check("auth and storage scaffolding", code == 0, "" if code == 0 else err(out))

    for name, path in CHAIN:
        if not path.exists():
            check(f"{name} exists", False, f"missing {path}")
            continue
        if name == "schema.sql":
            # The demo seed block inside schema.sql needs real auth users, so the
            # DDL around it is what runs here; the journey creates its own users.
            lines = path.read_text().splitlines()
            ddl = "\n".join(l for l in (lines[:1051] + lines[1209:])
                            if not l.strip().lower().startswith("create extension"))
            tmp = pathlib.Path("/tmp/journey-schema.sql")
            tmp.write_text(ddl)
            code, out = psql(f=tmp)
        else:
            code, out = psql(f=path)
        check(name, code == 0, "" if code == 0 else err(out))

    print("\n== 1. a new person signs up ==")
    code, out = psql(f"""insert into auth.users (id, email, raw_user_meta_data)
        values ('{COACH}', 'coach@example.com', '{{"full_name":"Ahmed Khaled"}}'::jsonb);""")
    check("the sign-up insert lands", code == 0, "" if code == 0 else err(out))
    row = one(f"select coalesce(role,'none')||' | '||coalesce(full_name,'none') from public.profiles where id='{COACH}';")
    check("a profiles row exists, role client, name carried over", row == "client | Ahmed Khaled", row)

    print("\n== 2. he registers as a coach, receipt uploaded ==")
    code, out = as_role("authenticated", COACH,
                        f"""insert into storage.objects (bucket_id, name, owner)
                            values ('coach-docs', '{COACH}/receipt.jpg', '{COACH}');""")
    check("the transfer receipt uploads to coach-docs", code == 0, "" if code == 0 else err(out))
    code, out = as_role("authenticated", COACH, f"""
        insert into public.coach_applications
          (id, user_id, full_name, email, specialities, years_experience, bio, verification_path, status, submitted_at)
        values ('{APP}', '{COACH}', 'Ahmed Khaled', 'coach@example.com', array['Strength'], 6,
                'Six years coaching lifters.', '{COACH}/receipt.jpg', 'pending', now());""")
    check("the application row is inserted as pending", code == 0, "" if code == 0 else err(out))
    status = one(f"select coalesce(status,'none') from public.coach_applications where id='{APP}';")
    check("it reads back pending", status == "pending", status)

    print("\n== 3. the admin approves it ==")
    psql(f"update public.profiles set role='admin' where id='{ADMIN}';")
    psql(f"insert into auth.users (id, email, raw_user_meta_data) values ('{ADMIN}', 'admin@example.com', '{{\"full_name\":\"Platform Admin\"}}'::jsonb) on conflict do nothing;")
    psql(f"update public.profiles set role='admin', full_name='Platform Admin' where id='{ADMIN}';")
    seen = as_role("authenticated", ADMIN, f"select count(*) from public.coach_applications where id='{APP}';")
    check("the admin can see the application", seen[1].strip().splitlines()[-1:] == ["1"], seen[1])
    receipt = as_role("authenticated", ADMIN,
                      f"select count(*) from storage.objects where bucket_id='coach-docs' and name='{COACH}/receipt.jpg';")
    check("the admin can open the receipt", receipt[1].strip().splitlines()[-1:] == ["1"], receipt[1])
    approved = as_role("authenticated", ADMIN,
                       f"select public.approve_coach_application('{APP}', true, 'receipt checked');")
    check("approve_coach_application runs", approved[0] == 0, "" if approved[0] == 0 else err(approved[1]))
    role = one(f"select coalesce(role,'none') from public.profiles where id='{COACH}';")
    check("his profile is now a coach", role == "coach", role)
    coach_row = one(f"select coalesce(display_name,'none')||' listed='||is_listed from public.coaches where id='{COACH}';")
    check("a coaches row exists with his display name", coach_row.startswith("Ahmed Khaled"), coach_row)

    print("\n== 4. the coach publishes a tier ==")
    code, out = as_role("authenticated", COACH, f"""
        insert into public.plans (id, coach_id, name, price_cents, currency, interval_months, is_active)
        values ('{PLAN}', '{COACH}', 'Monthly', 80000, 'EGP', 1, true);""")
    check("the coach inserts his tier", code == 0, "" if code == 0 else err(out))

    print("\n== 5. a client signs up, answers the questionnaire, pays by transfer ==")
    code, out = psql(f"""insert into auth.users (id, email, raw_user_meta_data)
        values ('{CLIENT}', 'client@example.com', '{{"full_name":"Nour Adel"}}'::jsonb);""")
    check("the client's sign-up lands", code == 0, "" if code == 0 else err(out))
    visible = as_role("authenticated", CLIENT, f"select count(*) from public.plans where id='{PLAN}';")
    check("the client can see the coach's published tier", visible[1].strip().splitlines()[-1:] == ["1"], visible[1])
    code, out = as_role("authenticated", CLIENT, f"""
        insert into public.client_goal_profiles
          (client_id, goal, weight_kg, height_cm, age, experience, days_per_week, environment, completed_at)
        values ('{CLIENT}', 'build_muscle', 82.5, 178, 27, 'intermediate', 4, 'gym', now());""")
    check("the goal questionnaire is saved", code == 0, "" if code == 0 else err(out))
    code, out = as_role("authenticated", CLIENT,
                        f"insert into storage.objects (bucket_id, name, owner) values ('receipts', '{CLIENT}/receipt.jpg', '{CLIENT}');")
    check("his transfer receipt uploads to the receipts bucket", code == 0, "" if code == 0 else err(out))
    code, out = as_role("authenticated", CLIENT, f"""
        insert into public.subscriptions (id, client_id, coach_id, plan_id, status, receipt_path, receipt_uploaded_at)
        values ('{SUB}', '{CLIENT}', '{COACH}', '{PLAN}', 'pending', '{CLIENT}/receipt.jpg', now());""")
    check("the pending subscription is inserted with its receipt", code == 0, "" if code == 0 else err(out))
    status = one(f"select coalesce(status,'none') from public.subscriptions where id='{SUB}';")
    check("it reads back pending", status == "pending", status)

    print("\n== 6. the admin approves the receipt ==")
    queue = as_role("authenticated", ADMIN,
                    "select count(*) from public.subscriptions where status='pending' and receipt_path is not null;")
    check("the receipt queue shows it", queue[1].strip().splitlines()[-1:] == ["1"], queue[1])
    client_receipt = as_role("authenticated", ADMIN,
                             f"select count(*) from storage.objects where bucket_id='receipts' and name='{CLIENT}/receipt.jpg';")
    check("the admin can open the client's receipt", client_receipt[1].strip().splitlines()[-1:] == ["1"], client_receipt[1])
    approved = as_role("authenticated", ADMIN,
                       f"select public.review_subscription('{SUB}', '{ADMIN}', 'active', 'seen in the bank');")
    check("review_subscription runs", approved[0] == 0, "" if approved[0] == 0 else err(approved[1]))
    row = one(f"""select status||' | period '||coalesce(current_period_end::text,'none') from public.subscriptions where id='{SUB}';""")
    check("the subscription is active with its period set", row.startswith("active | period 20"), row)
    payments = one(f"select count(*) from public.payments where subscription_id='{SUB}' and status='paid';")
    check("one paid payments row exists", payments == "1", payments)
    clients_count = one(f"select clients_count from public.coaches where id='{COACH}';")
    check("the coach's clients_count moved to 1", clients_count == "1", clients_count)

    print("\n== 7. the coach sees the client and his goal ==")
    subs = as_role("authenticated", COACH, f"select count(*) from public.subscriptions where client_id='{CLIENT}';")
    check("the coach reads the subscription", subs[1].strip().splitlines()[-1:] == ["1"], subs[1])
    goal = as_role("authenticated", COACH, f"select coalesce(goal,'none') from public.current_goal_profile where client_id='{CLIENT}';")
    check("the coach reads the goal profile", goal[1].strip().splitlines()[-1:] == ["build_muscle"], goal[1])
    name = as_role("authenticated", COACH, f"select coalesce(full_name,'none') from public.profiles where id='{CLIENT}';")
    check("the coach reads the client's name", name[1].strip().splitlines()[-1:] == ["Nour Adel"], name[1])

    print("\n== 8. the client logs a session, the coach reads it ==")
    code, out = as_role("authenticated", COACH, f"""
        insert into public.workouts (id, coach_id, title, level) values ('{WORKOUT}', '{COACH}', 'Upper A', 'intermediate');
        insert into public.workout_exercises (id, workout_id, name, sets, reps, position_index)
        values ('{EXERCISE}', '{WORKOUT}', 'Bench press', 4, '8', 0);
        insert into public.workout_assignments (id, workout_id, client_id, coach_id, scheduled_for)
        values ('{ASSIGNMENT}', '{WORKOUT}', '{CLIENT}', '{COACH}', current_date);""")
    check("the coach builds a workout and assigns it", code == 0, "" if code == 0 else err(out))
    code, out = as_role("authenticated", CLIENT, f"""
        insert into public.workout_logs (assignment_id, exercise_id, client_id, set_number, reps, weight_kg, rpe)
        values ('{ASSIGNMENT}', '{EXERCISE}', '{CLIENT}', 1, 8, 80, 8);""")
    check("the client logs a set", code == 0, "" if code == 0 else err(out))
    logged = as_role("authenticated", COACH, f"select count(*) from public.workout_logs where assignment_id='{ASSIGNMENT}';")
    check("the coach reads the logged set", logged[1].strip().splitlines()[-1:] == ["1"], logged[1])

    print()
    if failures:
        print(f"{len(failures)} FAILED", file=sys.stderr)
        for label, detail in failures:
            print(f"  {label}: {detail}", file=sys.stderr)
        return 1
    print("the whole journey passes")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
