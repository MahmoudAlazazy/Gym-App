-- ============================================================================
-- 22 - Demo data for the admin console
--
-- DEMO ONLY. Every account here ends in @demo.local and every payment and
-- subscription carries paymob_order_id starting 'demo-', so the whole thing can
-- be removed again with the two statements at the bottom of this file.
--
-- What it gives the console something to draw: six coaches with real-looking
-- cards, ten clients, one active subscription per client plus some history, and
-- paid payments spread over six months so the revenue chart, the sign-ups chart
-- and the commission split all have shape.
--
-- The demo accounts cannot sign in: their password hash is a placeholder, not a
-- real bcrypt hash. They exist so the tables have owners, nothing else.
--
-- Two client receipts and two coach verification documents are seeded, because a
-- review queue with nothing in it cannot be looked at. A receipt is a file in a
-- private bucket, so the images ship beside this file and are uploaded once:
--
--   receipts bucket    bbbbbbbb-0000-0000-0000-000000000001/demo-receipt-1.png
--                      bbbbbbbb-0000-0000-0000-000000000002/demo-receipt-2.png
--   coach-docs bucket  bbbbbbbb-0000-0000-0000-000000000011/demo-receipt-3.png
--                      bbbbbbbb-0000-0000-0000-000000000012/demo-receipt-4.png
--
-- In the dashboard: Storage, the bucket, "Upload file", and the file lands in a
-- folder named after the id above. Without the upload the queue says the file is
-- not in storage, which is the honest state and not a broken image.
--
-- Run it after schema.sql, 16, 18 and the console deltas. Idempotent: a second
-- run changes nothing.
-- ============================================================================

begin;

-- 1. accounts. The sign-up trigger makes each profile; the roles are set below.
insert into auth.users (instance_id, id, aud, role, email, encrypted_password,
  email_confirmed_at, created_at, updated_at, raw_app_meta_data, raw_user_meta_data,
  confirmation_token, recovery_token, email_change, email_change_token_new)
values
  ('00000000-0000-0000-0000-000000000000','aaaaaaaa-0000-0000-0000-000000000001','authenticated','authenticated','ahmed.coach@demo.local','demo-no-sign-in',now(),now() - interval '8 months',now(),'{"provider":"email","providers":["email"]}'::jsonb,'{"full_name":"أحمد خالد"}'::jsonb,'','','',''),
  ('00000000-0000-0000-0000-000000000000','aaaaaaaa-0000-0000-0000-000000000002','authenticated','authenticated','omar.coach@demo.local','demo-no-sign-in',now(),now() - interval '8 months',now(),'{"provider":"email","providers":["email"]}'::jsonb,'{"full_name":"عمر حسن"}'::jsonb,'','','',''),
  ('00000000-0000-0000-0000-000000000000','aaaaaaaa-0000-0000-0000-000000000003','authenticated','authenticated','sara.coach@demo.local','demo-no-sign-in',now(),now() - interval '8 months',now(),'{"provider":"email","providers":["email"]}'::jsonb,'{"full_name":"سارة نبيل"}'::jsonb,'','','',''),
  ('00000000-0000-0000-0000-000000000000','aaaaaaaa-0000-0000-0000-000000000004','authenticated','authenticated','youssef.coach@demo.local','demo-no-sign-in',now(),now() - interval '8 months',now(),'{"provider":"email","providers":["email"]}'::jsonb,'{"full_name":"يوسف إبراهيم"}'::jsonb,'','','',''),
  ('00000000-0000-0000-0000-000000000000','aaaaaaaa-0000-0000-0000-000000000005','authenticated','authenticated','hala.coach@demo.local','demo-no-sign-in',now(),now() - interval '8 months',now(),'{"provider":"email","providers":["email"]}'::jsonb,'{"full_name":"هالة سامي"}'::jsonb,'','','',''),
  ('00000000-0000-0000-0000-000000000000','aaaaaaaa-0000-0000-0000-000000000006','authenticated','authenticated','karim.coach@demo.local','demo-no-sign-in',now(),now() - interval '8 months',now(),'{"provider":"email","providers":["email"]}'::jsonb,'{"full_name":"كريم فتحي"}'::jsonb,'','','',''),
  ('00000000-0000-0000-0000-000000000000','bbbbbbbb-0000-0000-0000-000000000001','authenticated','authenticated','nour.client@demo.local','demo-no-sign-in',now(),now() - interval '5 days',now(),'{"provider":"email","providers":["email"]}'::jsonb,'{"full_name":"نور عادل"}'::jsonb,'','','',''),
  ('00000000-0000-0000-0000-000000000000','bbbbbbbb-0000-0000-0000-000000000002','authenticated','authenticated','menna.client@demo.local','demo-no-sign-in',now(),now() - interval '12 days',now(),'{"provider":"email","providers":["email"]}'::jsonb,'{"full_name":"Menna Tarek"}'::jsonb,'','','',''),
  ('00000000-0000-0000-0000-000000000000','bbbbbbbb-0000-0000-0000-000000000003','authenticated','authenticated','hassan.client@demo.local','demo-no-sign-in',now(),now() - interval '26 days',now(),'{"provider":"email","providers":["email"]}'::jsonb,'{"full_name":"حسن علي"}'::jsonb,'','','',''),
  ('00000000-0000-0000-0000-000000000000','bbbbbbbb-0000-0000-0000-000000000004','authenticated','authenticated','dina.client@demo.local','demo-no-sign-in',now(),now() - interval '41 days',now(),'{"provider":"email","providers":["email"]}'::jsonb,'{"full_name":"دينا محمود"}'::jsonb,'','','',''),
  ('00000000-0000-0000-0000-000000000000','bbbbbbbb-0000-0000-0000-000000000005','authenticated','authenticated','tarek.client@demo.local','demo-no-sign-in',now(),now() - interval '58 days',now(),'{"provider":"email","providers":["email"]}'::jsonb,'{"full_name":"طارق سمير"}'::jsonb,'','','',''),
  ('00000000-0000-0000-0000-000000000000','bbbbbbbb-0000-0000-0000-000000000006','authenticated','authenticated','salma.client@demo.local','demo-no-sign-in',now(),now() - interval '77 days',now(),'{"provider":"email","providers":["email"]}'::jsonb,'{"full_name":"سلمى حسني"}'::jsonb,'','','',''),
  ('00000000-0000-0000-0000-000000000000','bbbbbbbb-0000-0000-0000-000000000007','authenticated','authenticated','amr.client@demo.local','demo-no-sign-in',now(),now() - interval '96 days',now(),'{"provider":"email","providers":["email"]}'::jsonb,'{"full_name":"عمرو جمال"}'::jsonb,'','','',''),
  ('00000000-0000-0000-0000-000000000000','bbbbbbbb-0000-0000-0000-000000000008','authenticated','authenticated','rana.client@demo.local','demo-no-sign-in',now(),now() - interval '118 days',now(),'{"provider":"email","providers":["email"]}'::jsonb,'{"full_name":"رنا فؤاد"}'::jsonb,'','','',''),
  ('00000000-0000-0000-0000-000000000000','bbbbbbbb-0000-0000-0000-000000000009','authenticated','authenticated','khaled.client@demo.local','demo-no-sign-in',now(),now() - interval '141 days',now(),'{"provider":"email","providers":["email"]}'::jsonb,'{"full_name":"Khaled Mansour"}'::jsonb,'','','',''),
  ('00000000-0000-0000-0000-000000000000','bbbbbbbb-0000-0000-0000-000000000010','authenticated','authenticated','yara.client@demo.local','demo-no-sign-in',now(),now() - interval '166 days',now(),'{"provider":"email","providers":["email"]}'::jsonb,'{"full_name":"Yara Sameh"}'::jsonb,'','','',''),
  ('00000000-0000-0000-0000-000000000000','bbbbbbbb-0000-0000-0000-000000000011','authenticated','authenticated','mostafa.applicant@demo.local','demo-no-sign-in',now(),now() - interval '3 days',now(),'{"provider":"email","providers":["email"]}'::jsonb,'{"full_name":"Mostafa Zaki"}'::jsonb,'','','',''),
  ('00000000-0000-0000-0000-000000000000','bbbbbbbb-0000-0000-0000-000000000012','authenticated','authenticated','aya.applicant@demo.local','demo-no-sign-in',now(),now() - interval '6 days',now(),'{"provider":"email","providers":["email"]}'::jsonb,'{"full_name":"Aya Sherif"}'::jsonb,'','','',''),
  ('00000000-0000-0000-0000-000000000000','bbbbbbbb-0000-0000-0000-000000000013','authenticated','authenticated','sherif.applicant@demo.local','demo-no-sign-in',now(),now() - interval '9 days',now(),'{"provider":"email","providers":["email"]}'::jsonb,'{"full_name":"Sherif Adel"}'::jsonb,'','','','')
on conflict (id) do nothing;

-- the profiles the trigger just made: roles and sign-up dates
update public.profiles set role = 'coach' where id in ('aaaaaaaa-0000-0000-0000-000000000001', 'aaaaaaaa-0000-0000-0000-000000000002', 'aaaaaaaa-0000-0000-0000-000000000003', 'aaaaaaaa-0000-0000-0000-000000000004', 'aaaaaaaa-0000-0000-0000-000000000005', 'aaaaaaaa-0000-0000-0000-000000000006');
update public.profiles set created_at = now() - interval '5 days' where id = 'bbbbbbbb-0000-0000-0000-000000000001';
update public.profiles set created_at = now() - interval '12 days' where id = 'bbbbbbbb-0000-0000-0000-000000000002';
update public.profiles set created_at = now() - interval '26 days' where id = 'bbbbbbbb-0000-0000-0000-000000000003';
update public.profiles set created_at = now() - interval '41 days' where id = 'bbbbbbbb-0000-0000-0000-000000000004';
update public.profiles set created_at = now() - interval '58 days' where id = 'bbbbbbbb-0000-0000-0000-000000000005';
update public.profiles set created_at = now() - interval '77 days' where id = 'bbbbbbbb-0000-0000-0000-000000000006';
update public.profiles set created_at = now() - interval '96 days' where id = 'bbbbbbbb-0000-0000-0000-000000000007';
update public.profiles set created_at = now() - interval '118 days' where id = 'bbbbbbbb-0000-0000-0000-000000000008';
update public.profiles set created_at = now() - interval '141 days' where id = 'bbbbbbbb-0000-0000-0000-000000000009';
update public.profiles set created_at = now() - interval '166 days' where id = 'bbbbbbbb-0000-0000-0000-000000000010';

-- 2. the coaches' cards
insert into public.coaches (id, display_name, headline, bio, specialty, city, years_experience,
  rating, reviews_count, is_listed, specialities)
values
  ('aaaaaaaa-0000-0000-0000-000000000001','أحمد خالد','Strength and hypertrophy coach','Ahmed coaches online and in person in Cairo.','Strength','Cairo',10,4.9,128,true,array['Strength']),
  ('aaaaaaaa-0000-0000-0000-000000000002','عمر حسن','Fat loss and conditioning','Omar coaches online and in person in Alexandria.','Fat loss','Alexandria',7,4.8,91,true,array['Fat loss']),
  ('aaaaaaaa-0000-0000-0000-000000000003','سارة نبيل','Mobility and postpartum training','Sara coaches online and in person in Giza.','Mobility','Giza',6,5.0,47,true,array['Mobility']),
  ('aaaaaaaa-0000-0000-0000-000000000004','يوسف إبراهيم','Powerlifting and meet prep','Youssef coaches online and in person in Cairo.','Powerlifting','Cairo',9,4.7,63,true,array['Powerlifting']),
  ('aaaaaaaa-0000-0000-0000-000000000005','هالة سامي','Nutrition and habit coaching','Hala coaches online and in person in Mansoura.','Nutrition','Mansoura',5,4.6,38,true,array['Nutrition']),
  ('aaaaaaaa-0000-0000-0000-000000000006','كريم فتحي','Beginner-friendly strength','Karim coaches online and in person in Aswan.','Strength','Aswan',4,4.5,21,true,array['Strength'])
on conflict (id) do update set display_name = excluded.display_name, headline = excluded.headline,
  bio = excluded.bio, specialty = excluded.specialty, city = excluded.city,
  years_experience = excluded.years_experience, rating = excluded.rating,
  reviews_count = excluded.reviews_count, is_listed = true, specialities = excluded.specialities;

-- 3. tiers
insert into public.plans (id, coach_id, name, price_cents, currency, interval_months, is_active)
values
  ('cccccccc-0000-0000-0000-000000000001','aaaaaaaa-0000-0000-0000-000000000001','Starter',60000,'EGP',1,true),
  ('cccccccc-0000-0000-0000-000000000002','aaaaaaaa-0000-0000-0000-000000000001','Pro',150000,'EGP',1,true),
  ('cccccccc-0000-0000-0000-000000000003','aaaaaaaa-0000-0000-0000-000000000002','Starter',60000,'EGP',1,true),
  ('cccccccc-0000-0000-0000-000000000004','aaaaaaaa-0000-0000-0000-000000000002','Pro',150000,'EGP',1,true),
  ('cccccccc-0000-0000-0000-000000000005','aaaaaaaa-0000-0000-0000-000000000003','Starter',60000,'EGP',1,true),
  ('cccccccc-0000-0000-0000-000000000006','aaaaaaaa-0000-0000-0000-000000000003','Pro',150000,'EGP',1,true),
  ('cccccccc-0000-0000-0000-000000000007','aaaaaaaa-0000-0000-0000-000000000004','Starter',60000,'EGP',1,true),
  ('cccccccc-0000-0000-0000-000000000008','aaaaaaaa-0000-0000-0000-000000000004','Pro',150000,'EGP',1,true),
  ('cccccccc-0000-0000-0000-000000000009','aaaaaaaa-0000-0000-0000-000000000005','Starter',60000,'EGP',1,true),
  ('cccccccc-0000-0000-0000-000000000010','aaaaaaaa-0000-0000-0000-000000000005','Pro',150000,'EGP',1,true),
  ('cccccccc-0000-0000-0000-000000000011','aaaaaaaa-0000-0000-0000-000000000006','Starter',60000,'EGP',1,true),
  ('cccccccc-0000-0000-0000-000000000012','aaaaaaaa-0000-0000-0000-000000000006','Pro',150000,'EGP',1,true)
on conflict (id) do nothing;

-- 4. subscriptions: one active per client, which is what the unique index allows,
--    plus a canceled history row for every third client.
insert into public.subscriptions (id, client_id, coach_id, plan_id, status, started_at,
  current_period_end, created_at, paymob_order_id)
values
  ('dddddddd-0000-0000-0000-000000000001','bbbbbbbb-0000-0000-0000-000000000001','aaaaaaaa-0000-0000-0000-000000000001','cccccccc-0000-0000-0000-000000000002','active',now() - interval '3 days',now() + interval '27 days',now() - interval '3 days','demo-sub-1'),
  ('dddddddd-0000-0000-0000-000000000002','bbbbbbbb-0000-0000-0000-000000000001','aaaaaaaa-0000-0000-0000-000000000003','cccccccc-0000-0000-0000-000000000005','canceled',now() - interval '5 days',now() - interval '-25 days',now() - interval '5 days','demo-sub-2'),
  ('dddddddd-0000-0000-0000-000000000003','bbbbbbbb-0000-0000-0000-000000000002','aaaaaaaa-0000-0000-0000-000000000002','cccccccc-0000-0000-0000-000000000003','active',now() - interval '6 days',now() + interval '24 days',now() - interval '6 days','demo-sub-3'),
  ('dddddddd-0000-0000-0000-000000000004','bbbbbbbb-0000-0000-0000-000000000003','aaaaaaaa-0000-0000-0000-000000000003','cccccccc-0000-0000-0000-000000000005','active',now() - interval '13 days',now() + interval '17 days',now() - interval '13 days','demo-sub-4'),
  ('dddddddd-0000-0000-0000-000000000005','bbbbbbbb-0000-0000-0000-000000000004','aaaaaaaa-0000-0000-0000-000000000004','cccccccc-0000-0000-0000-000000000008','active',now() - interval '20 days',now() + interval '10 days',now() - interval '20 days','demo-sub-5'),
  ('dddddddd-0000-0000-0000-000000000006','bbbbbbbb-0000-0000-0000-000000000004','aaaaaaaa-0000-0000-0000-000000000006','cccccccc-0000-0000-0000-000000000011','canceled',now() - interval '41 days',now() - interval '11 days',now() - interval '41 days','demo-sub-6'),
  ('dddddddd-0000-0000-0000-000000000007','bbbbbbbb-0000-0000-0000-000000000005','aaaaaaaa-0000-0000-0000-000000000005','cccccccc-0000-0000-0000-000000000009','active',now() - interval '29 days',now() + interval '1 days',now() - interval '29 days','demo-sub-7'),
  ('dddddddd-0000-0000-0000-000000000008','bbbbbbbb-0000-0000-0000-000000000006','aaaaaaaa-0000-0000-0000-000000000006','cccccccc-0000-0000-0000-000000000011','active',now() - interval '38 days',now() + interval '-8 days',now() - interval '38 days','demo-sub-8'),
  ('dddddddd-0000-0000-0000-000000000009','bbbbbbbb-0000-0000-0000-000000000007','aaaaaaaa-0000-0000-0000-000000000001','cccccccc-0000-0000-0000-000000000002','active',now() - interval '48 days',now() + interval '-18 days',now() - interval '48 days','demo-sub-9'),
  ('dddddddd-0000-0000-0000-000000000010','bbbbbbbb-0000-0000-0000-000000000007','aaaaaaaa-0000-0000-0000-000000000003','cccccccc-0000-0000-0000-000000000005','canceled',now() - interval '96 days',now() - interval '66 days',now() - interval '96 days','demo-sub-10'),
  ('dddddddd-0000-0000-0000-000000000011','bbbbbbbb-0000-0000-0000-000000000008','aaaaaaaa-0000-0000-0000-000000000002','cccccccc-0000-0000-0000-000000000003','active',now() - interval '59 days',now() + interval '-29 days',now() - interval '59 days','demo-sub-11'),
  ('dddddddd-0000-0000-0000-000000000012','bbbbbbbb-0000-0000-0000-000000000009','aaaaaaaa-0000-0000-0000-000000000003','cccccccc-0000-0000-0000-000000000005','active',now() - interval '70 days',now() + interval '-40 days',now() - interval '70 days','demo-sub-12'),
  ('dddddddd-0000-0000-0000-000000000013','bbbbbbbb-0000-0000-0000-000000000010','aaaaaaaa-0000-0000-0000-000000000004','cccccccc-0000-0000-0000-000000000008','active',now() - interval '83 days',now() + interval '-53 days',now() - interval '83 days','demo-sub-13'),
  ('dddddddd-0000-0000-0000-000000000014','bbbbbbbb-0000-0000-0000-000000000010','aaaaaaaa-0000-0000-0000-000000000006','cccccccc-0000-0000-0000-000000000011','canceled',now() - interval '166 days',now() - interval '136 days',now() - interval '166 days','demo-sub-14')
on conflict (id) do nothing;

-- 4b. two subscriptions waiting on a receipt, so the receipt queue has something
--     in it. Written only when 20-subscription-receipts.sql has been run, because
--     the receipt columns come from that file.
do $$
begin
  if exists (
    select 1 from information_schema.columns
     where table_schema = 'public' and table_name = 'subscriptions' and column_name = 'receipt_path'
  ) then
    insert into public.subscriptions (id, client_id, coach_id, plan_id, status, started_at,
      current_period_end, created_at, paymob_order_id, receipt_path, receipt_uploaded_at)
    values
      ('dddddddd-0000-0000-0000-000000000015','bbbbbbbb-0000-0000-0000-000000000001','aaaaaaaa-0000-0000-0000-000000000002','cccccccc-0000-0000-0000-000000000003','pending',null,null,now() - interval '1 days','demo-sub-15','bbbbbbbb-0000-0000-0000-000000000001/demo-receipt-1.png',now() - interval '1 days'),
      ('dddddddd-0000-0000-0000-000000000016','bbbbbbbb-0000-0000-0000-000000000002','aaaaaaaa-0000-0000-0000-000000000001','cccccccc-0000-0000-0000-000000000002','pending',null,null,now() - interval '2 days','demo-sub-16','bbbbbbbb-0000-0000-0000-000000000002/demo-receipt-2.png',now() - interval '2 days')
    on conflict (id) do nothing;
  end if;
end $$;

-- 5. paid payments spread over six months
insert into public.payments (id, subscription_id, paymob_order_id, amount_cents, currency, status, created_at)
values
  ('eeeeeeee-0000-0000-0000-000000000001','dddddddd-0000-0000-0000-000000000001','demo-pay-1',150000,'EGP','paid',now() - interval '3 days'),
  ('eeeeeeee-0000-0000-0000-000000000002','dddddddd-0000-0000-0000-000000000002','demo-pay-2',60000,'EGP','paid',now() - interval '5 days'),
  ('eeeeeeee-0000-0000-0000-000000000003','dddddddd-0000-0000-0000-000000000002','demo-pay-3',60000,'EGP','refunded',now() - interval '0 days'),
  ('eeeeeeee-0000-0000-0000-000000000004','dddddddd-0000-0000-0000-000000000003','demo-pay-4',60000,'EGP','paid',now() - interval '6 days'),
  ('eeeeeeee-0000-0000-0000-000000000005','dddddddd-0000-0000-0000-000000000003','demo-pay-5',60000,'EGP','failed',now() - interval '0 days'),
  ('eeeeeeee-0000-0000-0000-000000000006','dddddddd-0000-0000-0000-000000000004','demo-pay-6',60000,'EGP','paid',now() - interval '13 days'),
  ('eeeeeeee-0000-0000-0000-000000000007','dddddddd-0000-0000-0000-000000000005','demo-pay-7',150000,'EGP','paid',now() - interval '20 days'),
  ('eeeeeeee-0000-0000-0000-000000000008','dddddddd-0000-0000-0000-000000000006','demo-pay-8',60000,'EGP','paid',now() - interval '41 days'),
  ('eeeeeeee-0000-0000-0000-000000000009','dddddddd-0000-0000-0000-000000000006','demo-pay-9',60000,'EGP','paid',now() - interval '11 days'),
  ('eeeeeeee-0000-0000-0000-000000000010','dddddddd-0000-0000-0000-000000000006','demo-pay-10',60000,'EGP','refunded',now() - interval '26 days'),
  ('eeeeeeee-0000-0000-0000-000000000011','dddddddd-0000-0000-0000-000000000007','demo-pay-11',60000,'EGP','paid',now() - interval '29 days'),
  ('eeeeeeee-0000-0000-0000-000000000012','dddddddd-0000-0000-0000-000000000008','demo-pay-12',60000,'EGP','paid',now() - interval '38 days'),
  ('eeeeeeee-0000-0000-0000-000000000013','dddddddd-0000-0000-0000-000000000008','demo-pay-13',60000,'EGP','paid',now() - interval '8 days'),
  ('eeeeeeee-0000-0000-0000-000000000014','dddddddd-0000-0000-0000-000000000008','demo-pay-14',60000,'EGP','failed',now() - interval '31 days'),
  ('eeeeeeee-0000-0000-0000-000000000015','dddddddd-0000-0000-0000-000000000009','demo-pay-15',150000,'EGP','paid',now() - interval '48 days'),
  ('eeeeeeee-0000-0000-0000-000000000016','dddddddd-0000-0000-0000-000000000009','demo-pay-16',150000,'EGP','paid',now() - interval '18 days'),
  ('eeeeeeee-0000-0000-0000-000000000017','dddddddd-0000-0000-0000-000000000010','demo-pay-17',60000,'EGP','paid',now() - interval '96 days'),
  ('eeeeeeee-0000-0000-0000-000000000018','dddddddd-0000-0000-0000-000000000010','demo-pay-18',60000,'EGP','paid',now() - interval '66 days'),
  ('eeeeeeee-0000-0000-0000-000000000019','dddddddd-0000-0000-0000-000000000010','demo-pay-19',60000,'EGP','paid',now() - interval '36 days'),
  ('eeeeeeee-0000-0000-0000-000000000020','dddddddd-0000-0000-0000-000000000010','demo-pay-20',60000,'EGP','paid',now() - interval '6 days'),
  ('eeeeeeee-0000-0000-0000-000000000021','dddddddd-0000-0000-0000-000000000010','demo-pay-21',60000,'EGP','refunded',now() - interval '81 days'),
  ('eeeeeeee-0000-0000-0000-000000000022','dddddddd-0000-0000-0000-000000000011','demo-pay-22',60000,'EGP','paid',now() - interval '59 days'),
  ('eeeeeeee-0000-0000-0000-000000000023','dddddddd-0000-0000-0000-000000000011','demo-pay-23',60000,'EGP','paid',now() - interval '29 days'),
  ('eeeeeeee-0000-0000-0000-000000000024','dddddddd-0000-0000-0000-000000000012','demo-pay-24',60000,'EGP','paid',now() - interval '70 days'),
  ('eeeeeeee-0000-0000-0000-000000000025','dddddddd-0000-0000-0000-000000000012','demo-pay-25',60000,'EGP','paid',now() - interval '40 days'),
  ('eeeeeeee-0000-0000-0000-000000000026','dddddddd-0000-0000-0000-000000000012','demo-pay-26',60000,'EGP','paid',now() - interval '10 days'),
  ('eeeeeeee-0000-0000-0000-000000000027','dddddddd-0000-0000-0000-000000000013','demo-pay-27',150000,'EGP','paid',now() - interval '83 days'),
  ('eeeeeeee-0000-0000-0000-000000000028','dddddddd-0000-0000-0000-000000000013','demo-pay-28',150000,'EGP','paid',now() - interval '53 days'),
  ('eeeeeeee-0000-0000-0000-000000000029','dddddddd-0000-0000-0000-000000000013','demo-pay-29',150000,'EGP','paid',now() - interval '23 days'),
  ('eeeeeeee-0000-0000-0000-000000000030','dddddddd-0000-0000-0000-000000000013','demo-pay-30',150000,'EGP','failed',now() - interval '76 days'),
  ('eeeeeeee-0000-0000-0000-000000000031','dddddddd-0000-0000-0000-000000000014','demo-pay-31',60000,'EGP','paid',now() - interval '166 days'),
  ('eeeeeeee-0000-0000-0000-000000000032','dddddddd-0000-0000-0000-000000000014','demo-pay-32',60000,'EGP','paid',now() - interval '136 days'),
  ('eeeeeeee-0000-0000-0000-000000000033','dddddddd-0000-0000-0000-000000000014','demo-pay-33',60000,'EGP','paid',now() - interval '106 days'),
  ('eeeeeeee-0000-0000-0000-000000000034','dddddddd-0000-0000-0000-000000000014','demo-pay-34',60000,'EGP','paid',now() - interval '76 days'),
  ('eeeeeeee-0000-0000-0000-000000000035','dddddddd-0000-0000-0000-000000000014','demo-pay-35',60000,'EGP','paid',now() - interval '46 days'),
  ('eeeeeeee-0000-0000-0000-000000000036','dddddddd-0000-0000-0000-000000000014','demo-pay-36',60000,'EGP','paid',now() - interval '16 days'),
  ('eeeeeeee-0000-0000-0000-000000000037','dddddddd-0000-0000-0000-000000000014','demo-pay-37',60000,'EGP','refunded',now() - interval '151 days')
on conflict (id) do nothing;

-- 6. goals, so the clients list is not a wall of blanks
insert into public.client_goal_profiles (client_id, goal, weight_kg, height_cm, age, experience,
  days_per_week, environment, completed_at)
values
  ('bbbbbbbb-0000-0000-0000-000000000001','build_muscle',70.0,165.0,22,'intermediate',4,'gym',now() - interval '3 days'),
  ('bbbbbbbb-0000-0000-0000-000000000002','lose_weight',72.5,166.0,23,'beginner',3,'gym',now() - interval '10 days'),
  ('bbbbbbbb-0000-0000-0000-000000000003','get_in_shape',75.0,167.0,24,'beginner',3,'gym',now() - interval '24 days'),
  ('bbbbbbbb-0000-0000-0000-000000000004','build_muscle',77.5,168.0,25,'advanced',5,'gym',now() - interval '39 days'),
  ('bbbbbbbb-0000-0000-0000-000000000005','general_fitness',80.0,169.0,26,'intermediate',4,'gym',now() - interval '56 days'),
  ('bbbbbbbb-0000-0000-0000-000000000006','lose_weight',82.5,170.0,27,'beginner',2,'gym',now() - interval '75 days'),
  ('bbbbbbbb-0000-0000-0000-000000000007','build_muscle',85.0,171.0,28,'intermediate',4,'gym',now() - interval '94 days'),
  ('bbbbbbbb-0000-0000-0000-000000000008','get_in_shape',87.5,172.0,29,'beginner',3,'gym',now() - interval '116 days'),
  ('bbbbbbbb-0000-0000-0000-000000000009','general_fitness',90.0,173.0,30,'advanced',5,'gym',now() - interval '139 days'),
  ('bbbbbbbb-0000-0000-0000-000000000010','lose_weight',92.5,174.0,31,'intermediate',4,'gym',now() - interval '164 days')
on conflict do nothing;

-- 7. coach applications: two waiting, one already approved
insert into public.coach_applications (id, user_id, full_name, email, phone, country,
  specialities, years_experience, certifications, bio, status, submitted_at, verification_path)
values
  ('ffffffff-0000-0000-0000-000000000001','bbbbbbbb-0000-0000-0000-000000000011','Mostafa Zaki','mostafa@example.com','+201000000000','Egypt',array['Strength','Nutrition'],4,'NSCA-CPT','Mostafa has coached online for 4 years, mostly beginners.','pending',now() - interval '3 days','bbbbbbbb-0000-0000-0000-000000000011/demo-receipt-3.png'),
  ('ffffffff-0000-0000-0000-000000000002','bbbbbbbb-0000-0000-0000-000000000012','Aya Sherif','aya@example.com','+201000000001','Egypt',array['Strength','Nutrition'],5,'NSCA-CPT','Aya has coached online for 5 years, mostly beginners.','pending',now() - interval '6 days','bbbbbbbb-0000-0000-0000-000000000012/demo-receipt-4.png'),
  ('ffffffff-0000-0000-0000-000000000003','bbbbbbbb-0000-0000-0000-000000000013','Sherif Adel','sherif@example.com','+201000000002','Egypt',array['Strength','Nutrition'],6,'NSCA-CPT','Sherif has coached online for 6 years, mostly beginners.','approved',now() - interval '9 days','bbbbbbbb-0000-0000-0000-000000000013/demo-receipt-4.png')
on conflict (id) do nothing;

commit;

-- ============================================================================
-- Remove it again: these two lines are the whole undo, and the order matters.
-- A payment whose subscription is gone stays behind with a null subscription_id
-- and keeps counting towards revenue, so delete payments first.
--
--   delete from public.payments where paymob_order_id like 'demo-%';
--   delete from auth.users where email like '%@demo.local';
--
-- The four demo images live in storage, not in these tables: delete the two
-- folders in the receipts and coach-docs buckets when the rest is gone.
-- ============================================================================
