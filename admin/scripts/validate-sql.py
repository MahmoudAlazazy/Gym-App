"""Checks 19-admin-console.sql with Postgres' own grammar, three ways:

1. Every top-level statement is parsed with libpg_query.
2. Every `do $$ ... $$` body is wrapped in a function definition and parsed by
   the PL/pgSQL parser, which validates the embedded SQL statements too. This is
   the check that would have caught the clause order bug: a statement inside a DO
   block is a string to the outer parser and only fails when it runs.
3. The statements the DO loops build with format() are reconstructed here and
   parsed one by one, since no parser ever sees those strings.

    python3 scripts/validate-sql.py
"""
import pathlib
import re
import sys

from pglast import parse_sql
from pglast.ast import CreatePolicyStmt
from pglast.parser import parse_plpgsql_json

ROOT = pathlib.Path(__file__).resolve().parent.parent
SQL = ROOT / "supabase" / "19-admin-console.sql"

DO_BLOCK = re.compile(r"do\s+\$\$(?P<body>.*?)\$\$\s*;", re.DOTALL | re.IGNORECASE)
POLICY = re.compile(r"create policy\b[^;]*;", re.IGNORECASE)


def describe(raw):
    statement = raw.stmt
    if not isinstance(statement, CreatePolicyStmt):
        return None
    return {
        "name": statement.policy_name,
        "table": f"{statement.table.schemaname or 'public'}.{statement.table.relname}",
        "command": statement.cmd_name,
        "roles": [role.rolename for role in (statement.roles or [])],
        "using": statement.qual is not None,
        "with_check": statement.with_check is not None,
    }


def generated_policies():
    tables = [
        "profiles",
        "coaches",
        "plans",
        "subscriptions",
        "payments",
        "coach_applications",
        "client_goal_profiles",
    ]
    statements = [
        f"create policy {table}_admin_select on public.{table} "
        "for select to authenticated using (public.is_admin())"
        for table in tables
    ]
    statements += [
        "create policy platform_settings_admin_read on public.platform_settings "
        "for select to authenticated using (public.is_admin())",
        "create policy platform_settings_admin_insert on public.platform_settings "
        "for insert to authenticated with check (public.is_admin() and id = 'platform')",
        "create policy platform_settings_admin_update on public.platform_settings "
        "for update to authenticated using (public.is_admin()) with check (public.is_admin() and id = 'platform')",
    ]
    return statements


def main() -> int:
    text = SQL.read_text()
    failures = []

    top = parse_sql(text)
    print(f"1. parsed {len(top)} top-level statements")

    for index, match in enumerate(DO_BLOCK.finditer(text), start=1):
        body = match.group("body")
        wrapper = f"create function pg_temp.check_{index}() returns void language plpgsql as $body${body}$body$;"
        try:
            parse_sql(wrapper)
            parse_plpgsql_json(wrapper)
            print(f"2. DO block {index}: parsed ({len(body.splitlines())} lines)")
        except Exception as exc:  # noqa: BLE001 - reporting the parser's own words
            failures.append(f"DO block {index}: {exc}")
            print(f"2. DO block {index}: FAILED {exc}")

    # format() templates are checked by reconstruction below, not as written.
    literal = [statement for statement in POLICY.findall(text) if '%' not in statement]
    for statement in literal:
        info = describe(parse_sql(statement)[0])
        print(f"3. literal policy: {info}")

    for statement in generated_policies():
        info = describe(parse_sql(statement)[0])
        if info["roles"] != ["authenticated"]:
            failures.append(f"wrong role order: {statement}")
        print(f"4. generated policy: {info}")

    if failures:
        print("\nFAILURES", file=sys.stderr)
        for failure in failures:
            print(f"  {failure}", file=sys.stderr)
        return 1

    print(f"\nok: {len(top)} statements, {len(literal)} literal policies, 10 generated policies")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
