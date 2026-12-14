"""Runs 19-admin-console.sql against a scratch PostgreSQL, twice, then exercises
the policies it created. Scratch only: a throwaway cluster in /tmp with the
minimum scaffolding the file expects.

    python3 scripts/scratch/run.py
"""
import pathlib
import sys

import subprocess

import pgserver

ROOT = pathlib.Path(__file__).resolve().parents[2]
DELTA = ROOT / "supabase" / "19-admin-console.sql"
FIXTURE = ROOT / "scripts" / "scratch" / "fixture.sql"

ADMIN = "00000000-0000-0000-0000-0000000000a1"
CLIENT = "00000000-0000-0000-0000-0000000000d1"
COACH = "00000000-0000-0000-0000-0000000000c1"

SOCKET_DIR = "/tmp/pgdata"

failures = []


def psql(sql: str, database: str = "scratch", stop_on_error: bool = True) -> tuple[int, str]:
    """Run a script through psql and return (exit code, output)."""
    args = ["psql", "-h", SOCKET_DIR, "-U", "postgres", "-d", database, "-X", "-q", "-f", "-"]
    if stop_on_error:
        args[1:1] = ["-v", "ON_ERROR_STOP=1"]
    result = subprocess.run(args, input=sql, capture_output=True, text=True)
    return result.returncode, (result.stdout + result.stderr).strip()


def last_value(output: str) -> str:
    """The last cell psql printed, whatever the surrounding formatting."""
    for line in reversed(output.splitlines()):
        cell = line.strip()
        if cell and set(cell) not in ({'-'}, {'('}, {')'}) and cell not in ('BEGIN', 'COMMIT', 'SET', '(1 row)'):
            return cell
    return ''


def check(label, ok, detail=""):
    print(f"{'PASS' if ok else 'FAIL'}  {label}{('  ' + detail) if detail else ''}")
    if not ok:
        failures.append(label)


def as_user(user_id: str, role: str, statement: str) -> str:
    """Run one statement as a signed-in user, the way PostgREST does it."""
    script = (
        "begin;\n"
        f"select set_config('request.jwt.claim.sub', '{user_id}', true);\n"
        f"select set_config('request.jwt.claim.role', '{role}', true);\n"
        f"set local role {role};\n"
        f"{statement}\n"
        "commit;\n"
    )
    _, out = psql(script)
    return out


def main() -> int:
    pgserver.get_server(SOCKET_DIR)
    psql("drop database if exists scratch;", database="postgres", stop_on_error=False)
    psql("create database scratch;", database="postgres")
    code, out = psql(FIXTURE.read_text())
    check("fixture loads", code == 0, "" if code == 0 else out[-200:])
    print("fixture loaded")

    code, out = psql(DELTA.read_text())
    check("delta runs on a fresh project", code == 0, "" if code == 0 else out[-400:])

    code, out = psql(DELTA.read_text())
    check("delta runs a second time unchanged", code == 0, "" if code == 0 else out[-400:])

    _, objects = psql(
        """
        select 'is_admin', count(*) from pg_proc p join pg_namespace n on n.oid = p.pronamespace
         where n.nspname = 'public' and p.proname = 'is_admin'
        union all
        select 'platform_settings', count(*) from information_schema.tables
         where table_schema = 'public' and table_name = 'platform_settings'
        union all
        select 'settings row', count(*) from public.platform_settings where id = 'platform'
        union all
        select 'revenue view', count(*) from information_schema.views
         where table_schema = 'public' and table_name = 'platform_revenue_monthly'
        union all
        select 'earnings view', count(*) from information_schema.views
         where table_schema = 'public' and table_name = 'coach_earnings'
        union all
        select 'admin policies', count(*) from pg_policies
         where policyname like '%\\_admin\\_select' or policyname like 'platform\\_settings\\_admin\\_%'
        union all
        select 'storage policy', count(*) from pg_policies
         where schemaname = 'storage' and policyname = 'coach_docs_admin_read'
        """,
    )
    print(objects)
    for needle in ["is_admin", "platform_settings", "settings row", "revenue view", "earnings view", "storage policy"]:
        check(f"{needle} present", any(line.strip().startswith(needle) and line.strip().endswith("1") for line in objects.splitlines()))

    check("is_admin true for the admin", last_value(as_user(ADMIN, "authenticated", "select public.is_admin();")) == "t")
    check("is_admin false for a client", last_value(as_user(CLIENT, "authenticated", "select public.is_admin();")) == "f")

    payments_as_admin = as_user(ADMIN, "authenticated", "select count(*) from public.payments;")
    payments_as_client = as_user(CLIENT, "authenticated", "select count(*) from public.payments;")
    admin_count = last_value(payments_as_admin)
    client_count = last_value(payments_as_client)
    check("admin reads both payments", admin_count == "2", f"admin saw {admin_count}")
    check("client still reads only his own", client_count == "1", f"client saw {client_count}")

    apps_as_admin = as_user(ADMIN, "authenticated", "select count(*) from public.coach_applications;")
    check("admin reads the application queue", last_value(apps_as_admin) == "1", f"admin saw {last_value(apps_as_admin)}")

    storage_admin = as_user(ADMIN, "authenticated", "select count(*) from storage.objects where bucket_id = 'coach-docs';")
    check("admin reads the receipt object", last_value(storage_admin) == "1", f"admin saw {last_value(storage_admin)}")

    approve_as_client = as_user(
        CLIENT, "authenticated",
        "select public.approve_coach_application('00000000-0000-0000-0000-0000000000b1', true);",
    )
    check("a client cannot approve", "admin only" in approve_as_client, approve_as_client.strip().splitlines()[-1][:80])

    approve_as_admin = as_user(
        ADMIN, "authenticated",
        "select public.approve_coach_application('00000000-0000-0000-0000-0000000000b1', true, 'checked the receipt');",
    )
    check("an admin can approve", "approved" in approve_as_admin, approve_as_admin.strip().splitlines()[-1][:80])

    _, promoted = psql(
        """
        update public.profiles p set role = 'admin'
          from auth.users u
         where u.id = p.id and lower(u.email) = lower('coach@example.com')
        returning p.id, p.role, u.email, p.phone;
        """,
    )
    check("promotion by email returns the row", "admin" in promoted and "coach@example.com" in promoted)

    print()
    if failures:
        print(f"{len(failures)} FAILED: {failures}", file=sys.stderr)
        return 1
    print("all checks passed")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
