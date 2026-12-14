"""Runs the whole chain, then the demo seed twice, then prints the figures the
console's Overview, Money and Coaches screens are built from.

    python3 scripts/scratch/run-demo.py
"""
import pathlib
import sys

import chain

ROOT = pathlib.Path(__file__).resolve().parents[2]
SEED = ROOT / "supabase" / "22-demo-data.sql"
DB = "demo"


def main():
    failures = 0
    for name, ok, err in chain.build(DB):
        print(f"  {'PASS' if ok else 'FAIL'}  chain: {name}" + (f"  |  {err.splitlines()[0]}" if err else ""))
        failures += 0 if ok else 1

    for run in (1, 2):
        code, out = chain.psql(f=SEED, db=DB)
        print(f"  {'PASS' if code == 0 else 'FAIL'}  demo seed, run {run}" + (f"  |  {out.splitlines()[0]}" if code else ""))
        failures += 0 if code == 0 else 1

    def q(sql):
        return chain.psql(sql, db=DB)[1]

    print("\n== what the console would read ==")
    print("coaches / clients / active subs:",
          q("""select (select count(*) from public.coaches)
                   ||' / '||(select count(*) from public.profiles where role='client')
                   ||' / '||(select count(*) from public.subscriptions where status='active');"""))
    print("sum of coaches.clients_count:", q("select coalesce(sum(clients_count),0) from public.coaches;"))
    print("revenue by month (view):")
    print(q("select month||'  '||gross_cents||' '||currency||'  payments='||payment_count from public.platform_revenue_monthly order by month;"))
    print("coach earnings (view):")
    print(q("select c.display_name||'  '||e.gross_cents||' '||e.currency||'  payments='||e.payment_count from public.coach_earnings e join public.coaches c on c.id=e.coach_id order by e.gross_cents desc;"))
    print("sign-ups per week (last 8 weeks):")
    print(q("""select to_char(date_trunc('week', created_at),'MM-DD')||'  '||count(*)
                 from public.profiles where role='client' and created_at > now() - interval '8 weeks'
                group by date_trunc('week', created_at) order by date_trunc('week', created_at);"""))
    print("payments by status:", q("select status||'='||count(*) from public.payments group by status order by 1;"))
    print("applications by status:", q("select status||'='||count(*) from public.coach_applications group by status order by 1;"))

    print("\n== the undo, as written in the file ==")
    print(q("delete from public.payments where paymob_order_id like 'demo-%';"))
    print(q("delete from auth.users where email like '%@demo.local';"))
    print("after the undo -> coaches / clients / payments / subs:",
          q("""select (select count(*) from public.coaches)
                   ||' / '||(select count(*) from public.profiles where role='client')
                   ||' / '||(select count(*) from public.payments)
                   ||' / '||(select count(*) from public.subscriptions);"""))

    return 1 if failures else 0


if __name__ == "__main__":
    raise SystemExit(main())
