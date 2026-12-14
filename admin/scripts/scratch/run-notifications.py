"""Tests 24-notifications.sql on a real Postgres: the two decision functions write
the message in the same transaction, a broken message never fails a decision, a
failed decision leaves no message, and nobody but the owner can read or write it."""
import chain, pgserver

DB = "notify"
ADMIN = "a1000000-0000-0000-0000-00000000000a"
APP1 = "b1000000-0000-0000-0000-000000000001"
APP2 = "b1000000-0000-0000-0000-000000000002"
APP3 = "b1000000-0000-0000-0000-000000000003"
COACH = "c1000000-0000-0000-0000-00000000000c"
CLIENT = "c1000000-0000-0000-0000-000000000001"
CLIENT2 = "c1000000-0000-0000-0000-000000000002"
PLAN = "d1000000-0000-0000-0000-00000000000d"
SUB1 = "e1000000-0000-0000-0000-000000000001"
SUB2 = "e1000000-0000-0000-0000-000000000002"

fails = []

def run(sql, uid=None, role="authenticated", as_role=None):
    head = ""
    if uid:
        head += (f"do $$ begin perform set_config('request.jwt.claim.sub','{uid}',false);"
                 f" perform set_config('request.jwt.claim.role','{role}',false); end $$;\n")
    if as_role:
        head += f"set role {as_role};\n"
    return chain.psql(head + sql, db=DB, stop=False)

def ok(name, cond, detail=""):
    print(f"  {'PASS' if cond else 'FAIL'}  {name}" + (f"  |  {detail}" if detail and not cond else ""))
    if not cond:
        fails.append(name)

def scalar(sql, uid=None, role="authenticated", as_role=None):
    return run(sql, uid=uid, role=role, as_role=as_role)[1].strip()

pgserver.get_server(chain.SOCKET_DIR)
print("chain + 24:")
for name, good, e in chain.build(DB):
    print(f"  {'PASS' if good else 'FAIL'}  {name}" + (f"  |  {e.splitlines()[0]}" if e else ""))
    if not good:
        fails.append("chain " + name)

seed = f"""
insert into auth.users (instance_id, id, aud, role, email, encrypted_password, email_confirmed_at, created_at, updated_at, raw_app_meta_data, raw_user_meta_data, confirmation_token, recovery_token, email_change, email_change_token_new)
values
 ('00000000-0000-0000-0000-000000000000','{ADMIN}','authenticated','authenticated','admin@notify.test','x',now(),now(),now(),'{{}}','{{"full_name":"Admin"}}','','','',''),
 ('00000000-0000-0000-0000-000000000000','{APP1}','authenticated','authenticated','one@notify.test','x',now(),now(),now(),'{{}}','{{"full_name":"Applicant One"}}','','','',''),
 ('00000000-0000-0000-0000-000000000000','{APP2}','authenticated','authenticated','two@notify.test','x',now(),now(),now(),'{{}}','{{"full_name":"Applicant Two"}}','','','',''),
 ('00000000-0000-0000-0000-000000000000','{APP3}','authenticated','authenticated','three@notify.test','x',now(),now(),now(),'{{}}','{{"full_name":"Applicant Three"}}','','','',''),
 ('00000000-0000-0000-0000-000000000000','{COACH}','authenticated','authenticated','coach@notify.test','x',now(),now(),now(),'{{}}','{{"full_name":"Coach"}}','','','',''),
 ('00000000-0000-0000-0000-000000000000','{CLIENT}','authenticated','authenticated','client@notify.test','x',now(),now(),now(),'{{}}','{{"full_name":"Client"}}','','','',''),
 ('00000000-0000-0000-0000-000000000000','{CLIENT2}','authenticated','authenticated','client2@notify.test','x',now(),now(),now(),'{{}}','{{"full_name":"Client Two"}}','','','','')
on conflict (id) do nothing;

update public.profiles set role = 'admin' where id = '{ADMIN}';
update public.profiles set role = 'coach' where id = '{COACH}';
insert into public.coaches (id, display_name, is_listed) values ('{COACH}','Coach',true) on conflict (id) do nothing;
insert into public.plans (id, coach_id, name, price_cents, currency, interval_months, is_active)
values ('{PLAN}','{COACH}','Monthly',150000,'EGP',1,true) on conflict (id) do nothing;

insert into public.coach_applications (id, user_id, full_name, email, country, specialities,
  years_experience, bio, verification_path, status, submitted_at)
values
 ('{APP1}','{APP1}','Applicant One','one@notify.test','Egypt',array['Strength'],4,'Bio one','{APP1}/doc.png','pending',now()),
 ('{APP2}','{APP2}','Applicant Two','two@notify.test','Egypt',array['Strength'],4,'Bio two','{APP2}/doc.png','pending',now()),
 ('{APP3}','{APP3}','Applicant Three','three@notify.test','Egypt',array['Strength'],4,'Bio three','{APP3}/doc.png','pending',now())
on conflict (id) do nothing;

insert into public.subscriptions (id, client_id, coach_id, plan_id, status, created_at, paymob_order_id)
values
 ('{SUB1}','{CLIENT}','{COACH}','{PLAN}','pending',now(),'test-sub-1'),
 ('{SUB2}','{CLIENT2}','{COACH}','{PLAN}','pending',now(),'test-sub-2')
on conflict (id) do nothing;
"""
code, out = run(seed)
ok("scenario accounts and rows", code == 0, out)

print("\n1. a decision writes the message")
out = run(f"select public.approve_coach_application('{APP1}', true, null);", ADMIN)[1]
ok("application approved", "approved" in out, out)
row = scalar(f"select kind||'|'||title||'|'||coalesce(body,'')||'|'||coalesce(read_at::text,'unread') from public.notifications where user_id = '{APP1}';")
ok("one unread notification for the applicant", row.startswith("application_approved|"), row)
out = run(f"select public.approve_coach_application('{APP2}', false, 'ID photo was unreadable.');", ADMIN)[1]
ok("application rejected", "rejected" in out, out)
body = scalar(f"select body from public.notifications where user_id = '{APP2}';")
ok("the rejection carries the reason", body == "ID photo was unreadable.", body)
out = run(f"select (public.review_subscription('{SUB1}','{ADMIN}','active','Transfer matches the plan.')).status;", ADMIN)[1]
ok("subscription approved", "active" in out, out)
kind = scalar(f"select kind from public.notifications where user_id = '{CLIENT}';")
ok("the client was told", kind == "subscription_approved", kind)
paid = scalar(f"select count(*) from public.payments where subscription_id = '{SUB1}' and status = 'paid';")
ok("the payment row is still written", paid == "1", paid)

print("\n2. a broken message cannot fail a decision")
run("alter table public.notifications rename to notifications_off;")
code, out = run(f"select public.approve_coach_application('{APP3}', true, null);", ADMIN)
ok("the approval still succeeds", "approved" in out, out)
status = scalar(f"select status from public.coach_applications where id = '{APP3}';")
ok("the decision stuck", status == "approved", status)
code, out = run("alter table public.notifications_off rename to notifications;")
ok("the table is back", code == 0, out)
count = scalar(f"select count(*) from public.notifications where user_id = '{APP3}';")
ok("no message was written for it", count == "0", count)

print("\n3. a failed decision leaves no message")
before = scalar("select count(*) from public.notifications;")
code, out = run(f"select public.review_subscription('{SUB2}','{ADMIN}','maybe',null);", ADMIN)
ok("the bad decision is refused", "ERROR" in out and "decision must be" in out, out)
after = scalar("select count(*) from public.notifications;")
ok("nothing was written", before == after, f"{before} -> {after}")

print("\n4. a client reads and marks only his own rows")
seen = scalar("select count(*)||'|'||count(distinct user_id) from public.notifications;", CLIENT, as_role="authenticated")
ok("he sees one row, his own", seen == "1|1", seen)
others = scalar(f"select count(*) from public.notifications where user_id = '{APP1}';", CLIENT, as_role="authenticated")
ok("another person's rows are invisible", others == "0", others)
run(f"update public.notifications set read_at = null where user_id = '{CLIENT}';", ADMIN, as_role="authenticated")
code, out = run("update public.notifications set read_at = now();", CLIENT, as_role="authenticated")
marked = scalar(f"select count(*) from public.notifications where user_id = '{CLIENT}' and read_at is not null;")
ok("he can mark his own read", code == 0 and marked == "1", f"{out} / marked={marked}")
code, out = run(f"update public.notifications set read_at = null where user_id = '{APP1}';", CLIENT, as_role="authenticated")
untouched = scalar(f"select count(*) from public.notifications where user_id = '{APP1}' and read_at is null;")
ok("he cannot touch another person's row", untouched == "1", f"{out} / untouched={untouched}")
code, out = run(f"insert into public.notifications (user_id, kind, title) values ('{CLIENT}','subscription_approved','forged');", CLIENT, as_role="authenticated")
ok("he cannot insert", "ERROR" in out, out)
code, out = run("delete from public.notifications;", CLIENT, as_role="authenticated")
ok("he cannot delete", "ERROR" in out or "DELETE 0" in out, out)
code, out = run("update public.notifications set title = 'rewritten';", CLIENT, as_role="authenticated")
ok("he cannot rewrite the text", "ERROR" in out, out)

print("\n5. an admin gets no more than his own rows")
own = scalar("select count(*) from public.notifications;", ADMIN, as_role="authenticated")
ok("an admin sees only his own rows", own == "0", own)
code, out = run(f"insert into public.notifications (user_id, kind, title) values ('{ADMIN}','subscription_approved','by hand');", ADMIN, as_role="authenticated")
ok("an admin cannot insert either", "ERROR" in out, out)

print("\n6. the guards are still there")
code, out = run(f"select public.approve_coach_application('{APP1}', true, null);", CLIENT)
ok("a client cannot approve an application", "ERROR" in out and "admin only" in out, out)
code, out = run(f"select public.review_subscription('{SUB2}','{CLIENT}','active',null);", CLIENT)
ok("a client cannot approve a subscription", "ERROR" in out, out)

print("\nRESULT:", "all pass" if not fails else f"{len(fails)} failed: {fails}")
raise SystemExit(1 if fails else 0)
