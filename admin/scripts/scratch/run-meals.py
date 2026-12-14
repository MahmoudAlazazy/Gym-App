"""Runs a migration file against a scratch PostgreSQL 16 shaped like the live
project, and reports pass or fail per check. Never touches the real project.

    python3 scripts/scratch/run-meals.py /downloads/13-meals-1a728103.sql
"""
import pathlib
import subprocess
import sys

import pgserver

ROOT = pathlib.Path(__file__).resolve().parents[2]
FIXTURE = ROOT / "scripts" / "scratch" / "meals-fixture.sql"
SOCKET_DIR = "/tmp/pgdata"

CLIENT = "00000000-0000-0000-0000-0000000000d1"
COACH = "00000000-0000-0000-0000-0000000000c1"

failures = []


def psql(sql: str, database: str = "scratch", stop_on_error: bool = True) -> tuple[int, str]:
    args = ["psql", "-h", SOCKET_DIR, "-U", "postgres", "-d", database, "-X", "-q", "-f", "-"]
    if stop_on_error:
        args[1:1] = ["-v", "ON_ERROR_STOP=1"]
    result = subprocess.run(args, input=sql, capture_output=True, text=True)
    return result.returncode, (result.stdout + result.stderr).strip()


def value(output: str) -> str:
    for line in reversed(output.splitlines()):
        cell = line.strip()
        if cell and set(cell) != {"-"} and cell not in ("(1 row)", "BEGIN", "COMMIT", "SET"):
            return cell
    return ""


def check(label: str, ok: bool, detail: str = "") -> None:
    print(f"{'PASS' if ok else 'FAIL'}  {label}{('  |  ' + detail) if detail else ''}")
    if not ok:
        failures.append((label, detail))


def main() -> int:
    if len(sys.argv) < 2:
        print("usage: run-meals.py <sql file>", file=sys.stderr)
        return 2
    target = pathlib.Path(sys.argv[1])
    text = target.read_text()

    pgserver.get_server(SOCKET_DIR)
    psql("drop database if exists scratch;", database="postgres", stop_on_error=False)
    psql("create database scratch;", database="postgres")

    code, out = psql("select name from pg_available_extensions where name = 'pg_trgm';")
    has_trgm = "pg_trgm" in out
    print(f"scratch cluster has pg_trgm: {has_trgm}")

    code, out = psql(FIXTURE.read_text())
    check("fixture with the old meal_photos shape loads", code == 0, "" if code == 0 else out[-300:])

    run_text = text
    if not has_trgm:
        run_text = "\n".join(line for line in text.splitlines() if "pg_trgm" not in line)
        print("note: pg_trgm is not in this scratch cluster, so its create extension line is skipped here")

    code, out = psql(run_text)
    check("runs clean on a project that already has the old meal_photos", code == 0, "" if code == 0 else out[-600:])

    code, out = psql(run_text)
    check("runs clean a second time", code == 0, "" if code == 0 else out[-600:])

    objects = psql(
        """
        select 'food_items', count(*) from information_schema.tables
         where table_schema='public' and table_name='food_items'
        union all select 'meal_entries', count(*) from information_schema.tables
         where table_schema='public' and table_name='meal_entries'
        union all select 'nutrition_targets', count(*) from information_schema.tables
         where table_schema='public' and table_name='nutrition_targets'
        union all select 'current_nutrition_target', count(*) from information_schema.views
         where table_schema='public' and table_name='current_nutrition_target'
        union all select 'meals bucket', count(*) from storage.buckets where id='meals'
        """,
    )[1]
    print(objects)
    for name in ("food_items", "meal_entries", "nutrition_targets", "current_nutrition_target", "meals bucket"):
        line = next((row for row in objects.splitlines() if row.strip().startswith(name)), "")
        check(f"{name} exists", line.strip().endswith("1"), line.strip())

    nullable = psql(
        "select is_nullable from information_schema.columns "
        "where table_schema='public' and table_name='meal_photos' and column_name='coach_id';"
    )[1]
    check("meal_photos.coach_id is nullable", value(nullable) == "YES", value(nullable))

    after = psql(
        "select column_name, data_type, is_nullable from information_schema.columns "
        "where table_schema='public' and table_name='meal_photos' order by ordinal_position;"
    )[1]
    kept = all(column in after for column in ("meal_type", "note", "calories", "taken_at"))
    check("the old columns are still there", kept, "")

    old_row = psql(
        "select meal_type || ' / ' || note || ' / ' || calories from public.meal_photos "
        "where storage_path like '%old-photo.jpg';"
    )[1]
    check("the existing row kept its values", "dinner / old note / 640" in old_row, value(old_row))

    filled = psql(
        f"""
        insert into public.meal_photos (client_id, storage_path, meal_slot)
        values ('{CLIENT}', '{CLIENT}/new-photo.jpg', 'breakfast')
        returning coach_id;
        """,
    )[1]
    check("the trigger fills coach_id from the active subscription", COACH in filled, value(filled))

    entry = psql(
        f"""
        insert into public.meal_entries (client_id, meal_slot, name, amount, energy_kcal)
        values ('{CLIENT}', 'lunch', 'Free text meal', 250, 430)
        returning coach_id;
        """,
    )[1]
    check("the same trigger fills meal_entries.coach_id", COACH in entry, value(entry))

    index = psql(
        "select indexdef from pg_indexes where schemaname='public' and indexname='meal_photos_coach_idx';"
    )[1]
    print(f"meal_photos_coach_idx -> {value(index)}")
    check("meal_photos_coach_idx is on (coach_id, eaten_on)", "eaten_on" in index, value(index))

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
