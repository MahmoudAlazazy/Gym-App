"""Exercises 23-admin-people.sql the way the console will: as an admin, as a
client, and as the service role, checking every guardrail actually refuses."""
import chain, pgserver

DB = "people"
ADMIN_A = "a0000000-0000-0000-0000-00000000000a"
ADMIN_B = "a0000000-0000-0000-0000-00000000000b"
CLIENT = "c0000000-0000-0000-0000-00000000000c"
COACH = "d0000000-0000-0000-0000-00000000000d"

fails = []

def run(sql, uid=None, role="authenticated"):
    head = ""
    if uid:
        head = (f"do $$ begin perform set_config('request.jwt.claim.sub','{uid}',false);"
                f" perform set_config('request.jwt.claim.role','{role}',false); end $$;\n")
    return chain.psql(head + sql, db=DB, stop=False)

def ok(name, cond, detail=""):
    print(f"  {'PASS' if cond else 'FAIL'}  {name}" + (f"  |  {detail}" if detail and not cond else ""))
    if not cond:
        fails.append(name)

def err(name, out):
    return "ERROR" in out.upper() or "error" in out

pgserver.get_server(chain.SOCKET_DIR)
print("chain + 23:")
for name, good, e in chain.build(DB):
    print(f"  {'PASS' if good else 'FAIL'}  {name}" + (f"  |  {e.splitlines()[0]}" if e else ""))
    if not good:
        fails.append("chain " + name)

# four accounts
seed = f"""
insert into auth.users (instance_id, id, aud, role, email, encrypted_password, email_confirmed_at, created_at, updated_at, raw_app_meta_data, raw_user_meta_data, confirmation_token, recovery_token, email_change, email_change_token_new)
values
 ('00000000-0000-0000-0000-000000000000','{ADMIN_A}','authenticated','authenticated','admin.a@people.test','x',now(),now(),now(),'{{}}','{{"full_name":"Admin A"}}','','','',''),
 ('00000000-0000-0000-0000-000000000000','{ADMIN_B}','authenticated','authenticated','admin.b@people.test','x',now(),now(),now(),'{{}}','{{"full_name":"Admin B"}}','','','',''),
 ('00000000-0000-0000-0000-000000000000','{CLIENT}','authenticated','authenticated','client@people.test','x',now(),now(),now(),'{{}}','{{"full_name":"Client C"}}','','','',''),
 ('00000000-0000-0000-0000-000000000000','{COACH}','authenticated','authenticated','coach@people.test','x',now(),now(),now(),'{{}}','{{"full_name":"Coach D"}}','','','','')
on conflict (id) do nothing;
update public.profiles set role = 'admin' where id in ('{ADMIN_A}','{ADMIN_B}');
update public.profiles set role = 'coach' where id = '{COACH}';
insert into public.coaches (id, display_name, is_listed) values ('{COACH}','Coach D',true) on conflict (id) do nothing;
"""
code, out = run(seed)
ok("accounts created", code == 0, out)

print("\n1. listing")
code, out = run("select count(*) from public.admin_accounts();", ADMIN_A)
ok("admin can list accounts", code == 0 and int(out.strip() or 0) >= 4, out)
code, out = run("select email from public.admin_accounts() where id = '%s';" % ADMIN_B, ADMIN_A)
ok("the list carries the email", code == 0 and "admin.b@people.test" in out, out)
code, out = run("select count(*) from public.admin_accounts();", CLIENT)
ok("a client is refused", "ERROR" in out and "only an admin" in out, out)
code, out = run("select count(*) from public.admin_accounts();")
ok("anon is refused", "ERROR" in out and "only an admin" in out, out)

print("\n2. role changes")
code, out = run("select (public.admin_set_role('%s','coach')).role;" % CLIENT, ADMIN_A)
ok("client promoted to coach", code == 0 and "coach" in out, out)
code, out = run("select is_listed from public.coaches where id = '%s';" % CLIENT)
ok("new coach gets an unlisted directory row", code == 0 and out.strip() == "f", out)
code, out = run("select (public.admin_set_role('%s','client')).role;" % CLIENT, ADMIN_A)
ok("coach demoted to client", code == 0 and "client" in out, out)
code, out = run("select (public.admin_set_role('%s','client')).role;" % ADMIN_A, ADMIN_A)
ok("an admin cannot demote himself", "ERROR" in out and "your own role" in out, out)
code, out = run("select (public.admin_set_role('%s','admin')).role;" % CLIENT, CLIENT)
ok("a client cannot change a role", "ERROR" in out and "only an admin" in out, out)
code, out = run("select public.admin_set_role('%s','king');" % CLIENT, ADMIN_A)
ok("an unknown role is refused", "ERROR" in out and "role must be" in out, out)

print("\n3. the last admin")
code, out = run("select (public.admin_set_role('%s','client')).role;" % ADMIN_B, "00000000-0000-0000-0000-000000000000", "service_role")
ok("service role demotes one of two admins", code == 0 and "client" in out, out)
code, out = run("select (public.admin_set_role('%s','client')).role;" % ADMIN_A, "00000000-0000-0000-0000-000000000000", "service_role")
ok("the last active admin cannot be demoted", "ERROR" in out and "last active admin" in out, out)

print("\n4. suspension")
code, out = run("select (public.admin_set_status('%s', true)).status;" % CLIENT, ADMIN_A)
ok("admin suspends a client", code == 0 and "suspended" in out, out)
code, out = run("select (banned_until is not null)::text from auth.users where id = '%s';" % CLIENT)
ok("the sign-in is banned too", code == 0 and out.strip() in ("t", "true"), out)
code, out = run("select (public.admin_set_status('%s', true)).status;" % ADMIN_A, ADMIN_A)
ok("an admin cannot suspend himself", "ERROR" in out and "your own account" in out, out)
code, out = run("select (public.admin_set_status('%s', true)).status;" % ADMIN_A, "00000000-0000-0000-0000-000000000000", "service_role")
ok("the last active admin cannot be suspended", "ERROR" in out and "last active admin" in out, out)
code, out = run("select (public.admin_set_status('%s', false)).status;" % CLIENT, ADMIN_A)
ok("restore clears the suspension", code == 0 and "active" in out, out)
code, out = run("select coalesce(banned_until::text,'null') from auth.users where id = '%s';" % CLIENT)
ok("restore clears the ban", code == 0 and out.strip() == "null", out)
code, out = run("select (public.admin_set_status('%s', true)).status;" % COACH, ADMIN_A)
ok("suspending a coach unlists him", code == 0 and "suspended" in out, out)
code, out = run("select is_listed from public.coaches where id = '%s';" % COACH)
ok("the coach row is out of the marketplace", code == 0 and out.strip() == "f", out)

print("\n5. direct writes are still closed")
code, out = run("set role authenticated;\nupdate public.profiles set role = 'admin' where id = '%s';\nreset role;" % CLIENT, CLIENT)
ok("a client cannot grant himself a role by writing the table", "ERROR" in out and "permission denied" in out.lower(), out)

print("\nRESULT:", "all pass" if not fails else f"{len(fails)} failed: {fails}")
raise SystemExit(1 if fails else 0)
