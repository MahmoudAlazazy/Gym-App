"""Runs a meals migration against a scratch PostgreSQL 16 shaped like the live
project (schema.sql already applied), and reports pass or fail per check.

    python3 scripts/scratch/run-meals-v2.py /downloads/13-meals-v2-f71e573f.sql

Never touches the real project. The file under test is read and executed as is.
"""
import pathlib
import subprocess
import sys

import pgserver

ROOT = pathlib.Path(__file__).resolve().parents[2]
FIXTURE = ROOT / "scripts" / "scratch" / "meals-fixture.sql"
SOCKET_DIR = "/tmp/pgdata"
DB = "scratch_v2"

COACH = "00000000-0000-0000-0000-0000000000c1"
CLIENT = "00000000-0000-0000-0000-0000000000d1"

failures = []


def psql(sql: str, database: str = DB, stop: bool = True):
    args = ["psql", "-h", SOCKET_DIR, "-U", "postgres", "-d", database, "-X", "-q", "-t", "-A", "-F", "|", "-f", "-"]
    if stop:
        args[1:1] = ["-v", "ON_ERROR_STOP=1"]
    r = subprocess.run(args, input=sql, capture_output=True, text=True)
    return r.returncode, (r.stdout + r.stderr).strip()


def check(label, ok, detail=""):
    print(f"{'PASS' if ok else 'FAIL'}  {label}" + (f"  |  {detail}" if detail else ""))
    if not ok:
        failures.append((label, detail))


def rows(sql):
    return psql(sql)[1]


def snapshot():
    """Everything the file could plausibly change, as one comparable blob."""
    parts = {}
    parts["columns"] = rows(
        """select column_name||' '||data_type||' '||is_nullable||' '||coalesce(column_default,'-')
             from information_schema.columns where table_schema='public' and table_name='meal_photos'
            order by column_name;"""
    )
    parts["constraints"] = rows(
        """select conname||' '||pg_get_constraintdef(oid) from pg_constraint
            where conrelid='public.meal_photos'::regclass order by conname;"""
    )
    parts["indexes"] = rows(
        """select indexname||' '||indexdef from pg_indexes
            where schemaname='public' and tablename='meal_photos' order by indexname;"""
    )
    parts["policies"] = rows(
        """select policyname||' '||cmd||' '||coalesce(qual,'-')||' '||coalesce(with_check,'-')
             from pg_policies where schemaname='public' and tablename='meal_photos' order by policyname;"""
    )
    parts["data"] = rows("select to_jsonb(m)::text from public.meal_photos m order by id;")
    parts["entries"] = rows("select to_jsonb(m)::text from public.meal_entries m order by id;")
    return parts


SEED = f"""
insert into public.meal_photos (client_id, coach_id, storage_path, meal_type, note, calories, taken_at)
values
  ('{CLIENT}', '{COACH}', '{CLIENT}/march.jpg',   'breakfast', 'march breakfast', 310, '2026-03-05 08:15+02'),
  ('{CLIENT}', '{COACH}', '{CLIENT}/april.jpg',   'dinner',    'april dinner',    720, '2026-04-10 20:00+02'),
  ('{CLIENT}', '{COACH}', '{CLIENT}/may.jpg',     'snack',     'may snack',       180, '2026-05-02 16:30+02'),
  ('{CLIENT}', '{COACH}', '{CLIENT}/today.jpg',   'breakfast', 'today breakfast', 400, now()),
  ('{CLIENT}', '{COACH}', '{CLIENT}/today2.jpg',  'lunch',     'today lunch',     600, now());
"""


def main():
    if len(sys.argv) < 2:
        print("usage: run-meals-v2.py <sql file>", file=sys.stderr)
        return 2
    target = pathlib.Path(sys.argv[1])
    text = target.read_text()

    pgserver.get_server(SOCKET_DIR)
    psql("drop database if exists %s;" % DB, database="postgres", stop=False)
    psql("create database %s;" % DB, database="postgres")

    check("scratch cluster has pg_trgm",
          "pg_trgm" in psql("select name from pg_available_extensions where name='pg_trgm';")[1])

    code, out = psql(FIXTURE.read_text())
    check("fixture with the old schema.sql meal_photos shape loads", code == 0, "" if code == 0 else out[-400:])

    code, out = psql(SEED)
    check("seed rows with past and today taken_at load", code == 0, "" if code == 0 else out[-400:])

    old_index = rows("select indexdef from pg_indexes where schemaname='public' and indexname='meal_photos_coach_idx';")
    before = snapshot()

    # ---- run 1 -------------------------------------------------------------
    code, out = psql(text)
    check("runs clean on a project that already has the old meal_photos", code == 0, "" if code == 0 else out[-800:])
    if code != 0:
        print("\nfirst run failed, nothing after this is meaningful", file=sys.stderr)
        return 1

    # 1. indexes
    day_idx = rows("select indexdef from pg_indexes where schemaname='public' and indexname='meal_photos_coach_day_idx';")
    check("meal_photos_coach_day_idx exists on (coach_id, eaten_on desc)",
          "eaten_on" in day_idx and "coach_id" in day_idx, day_idx or "(index absent)")
    old_after = rows("select indexdef from pg_indexes where schemaname='public' and indexname='meal_photos_coach_idx';")
    check("the old meal_photos_coach_idx is still there, unchanged",
          old_after == old_index and old_after != "", old_after or "(index gone)")

    # 2. backfill
    backfill = rows(
        """select storage_path||' | taken='||taken_at::date||' eaten='||eaten_on
                  ||' type='||meal_type||' slot='||meal_slot
             from public.meal_photos order by taken_at;"""
    )
    print(backfill)
    got = {}
    for line in backfill.splitlines():
        path, rest = line.split(" | ", 1)
        got[path.split("/")[-1]] = rest
    for name, day, slot in (
        ("march.jpg", "2026-03-05", "breakfast"),
        ("april.jpg", "2026-04-10", "dinner"),
        ("may.jpg", "2026-05-02", "snack"),
    ):
        detail = got.get(name, "(row missing)")
        check(f"backfill: {name} eaten_on = taken_at date ({day}) and meal_slot = {slot}",
              f"eaten={day}" in detail and f"slot={slot}" in detail, detail)
    for name in ("today.jpg", "today2.jpg"):
        detail = got.get(name, "(row missing)")
        check(f"backfill: {name} taken today keeps today",
              "eaten=" in detail and detail.split("eaten=")[1].split()[0] == detail.split("taken=")[1].split()[0],
              detail)
    check("backfill: today's breakfast row still ends up breakfast",
          "slot=breakfast" in got.get("today.jpg", ""), got.get("today.jpg", ""))
    check("backfill: today's lunch row stays lunch",
          "slot=lunch" in got.get("today2.jpg", ""), got.get("today2.jpg", ""))

    # 3. foreign key
    fk = rows(
        """select conname||' :: '||pg_get_constraintdef(oid) from pg_constraint
            where conrelid='public.meal_photos'::regclass and contype='f'
              and confrelid='public.coaches'::regclass;"""
    )
    check("coach foreign key is ON DELETE SET NULL", "ON DELETE SET NULL" in fk.upper(), fk or "(no fk)")

    # 4. first-round regressions
    objects = rows(
        """select 'food_items='||(select count(*) from information_schema.tables
             where table_schema='public' and table_name='food_items')
                ||' meal_entries='||(select count(*) from information_schema.tables
             where table_schema='public' and table_name='meal_entries')
                ||' nutrition_targets='||(select count(*) from information_schema.tables
             where table_schema='public' and table_name='nutrition_targets')
                ||' current_nutrition_target='||(select count(*) from information_schema.views
             where table_schema='public' and table_name='current_nutrition_target')
                ||' meals_bucket='||(select count(*) from storage.buckets where id='meals');"""
    )
    print(objects)
    check("food_items, meal_entries, nutrition_targets, current_nutrition_target and the meals bucket exist",
          "food_items=1" in objects and "meal_entries=1" in objects and "nutrition_targets=1" in objects
          and "current_nutrition_target=1" in objects and "meals_bucket=1" in objects, objects)

    nullable = rows(
        """select is_nullable from information_schema.columns
            where table_schema='public' and table_name='meal_photos' and column_name='coach_id';"""
    )
    check("meal_photos.coach_id is nullable", nullable == "YES", nullable)

    filled = rows(
        f"""insert into public.meal_photos (client_id, storage_path, meal_slot)
            values ('{CLIENT}', '{CLIENT}/after.jpg', 'dinner') returning coach_id;"""
    )
    check("the trigger fills coach_id from the active subscription", filled == COACH, filled or "(no row)")

    entry = rows(
        f"""insert into public.meal_entries (client_id, meal_slot, name, amount, energy_kcal)
            values ('{CLIENT}', 'lunch', 'Free text meal', 250, 430) returning coach_id;"""
    )
    check("the same trigger fills meal_entries.coach_id", entry == COACH, entry or "(no row)")

    after1 = snapshot()
    kept = all(
        column in after1["columns"] for column in ("meal_type", "note", "calories", "taken_at", "storage_path")
    )
    check("the old columns are still there", kept)
    check("coach_id is the only existing column whose shape changed",
          [l for l in before["columns"].splitlines() if l not in after1["columns"].splitlines()]
          == [l for l in before["columns"].splitlines() if l.startswith("coach_id ")]
          and [l for l in after1["columns"].splitlines() if l.startswith("coach_id ")] != [],
          "changed: " + str([l for l in before["columns"].splitlines() if l not in after1["columns"].splitlines()]))

    march = rows(
        "select meal_type||' / '||note||' / '||calories||' / '||storage_path from public.meal_photos "
        "where storage_path like '%march.jpg';"
    )
    check("the old row kept its own values", march == f"breakfast / march breakfast / 310 / {CLIENT}/march.jpg", march)

    # 5. second run changes nothing
    code, out = psql(text)
    check("runs clean a second time", code == 0, "" if code == 0 else out[-800:])
    after2 = snapshot()
    for key in ("columns", "constraints", "indexes", "policies", "data", "entries"):
        check(f"second run left {key} identical", before.get(key) is not None and after1[key] == after2[key],
              "" if after1[key] == after2[key] else f"changed: {after1[key]!r} -> {after2[key]!r}")

    # 6. deleting a coach
    photos_before = rows("select count(*) from public.meal_photos;")
    code, out = psql(f"delete from public.coaches where id = '{COACH}';")
    check("deleting the coach succeeds", code == 0, "" if code == 0 else out[-400:])
    survived = rows(
        "select count(*)||' photos, '||count(coach_id)||' with a coach, '||count(*) filter (where coach_id is null)||' null' "
        "from public.meal_photos;"
    )
    check("his clients' meal photos survive the coach delete with coach_id null",
          survived == f"{photos_before} photos, 0 with a coach, {photos_before} null", survived)

    # 7. the file claims it finds the foreign key by column, not by name
    psql("drop database if exists %s_b;" % DB, database="postgres", stop=False)
    psql("create database %s_b;" % DB, database="postgres")
    psql(FIXTURE.read_text(), database=DB + "_b")
    renamed = psql(
        "alter table public.meal_photos rename constraint meal_photos_coach_id_fkey "
        "to coach_link_odd_name;",
        database=DB + "_b",
    )
    check("a differently named coach constraint can be set up for the test", renamed[0] == 0, renamed[1][-300:]
          if renamed[0] else "")
    code, out = psql(text, database=DB + "_b")
    check("runs clean when the coach constraint has another name", code == 0, "" if code == 0 else out[-500:])
    fk_b = rows(
        """select conname||' :: '||pg_get_constraintdef(oid) from pg_constraint
            where conrelid='public.meal_photos'::regclass and contype='f'
              and confrelid='public.coaches'::regclass;""",
    ) if False else psql(
        """select conname||' :: '||pg_get_constraintdef(oid) from pg_constraint
            where conrelid='public.meal_photos'::regclass and contype='f'
              and confrelid='public.coaches'::regclass;""",
        database=DB + "_b",
    )[1]
    check("the foreign key found by column is now ON DELETE SET NULL", "ON DELETE SET NULL" in fk_b.upper(),
          fk_b or "(no fk)")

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
