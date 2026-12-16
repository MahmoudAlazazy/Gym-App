-- The pages the profile carries (support, terms, privacy) are content, not code:
-- an admin writes them, in both languages, and can leave one unpublished while
-- it is still being written. The app reads them and shows nothing of its own.
create table if not exists api.content_pages (
  id          uuid primary key default gen_random_uuid(),
  slug        text not null unique check (slug ~ '^[a-z][a-z0-9_-]{1,40}$'),
  title_ar    text not null,
  title_en    text not null,
  body_ar     text not null,
  body_en     text not null,
  published   boolean not null default false,
  updated_by  uuid references api.users(id) on delete set null,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);

insert into api.content_pages (slug, title_ar, title_en, body_ar, body_en, published)
values
  ('support',
   'الدعم والأسئلة',
   'Support and questions',
   'التطبيق بيوصلك بمدربك، وأي مشكلة في التمرين أو الأكل بتتكلم فيها معاه من الشات.
الاشتراك بيتجدد من صفحة العضويات، والدفع بيتم مع المدرب أو الجيم.
الكريدت هو جلسة عند مدربك وبيظهر في صفحة اشتراكك.
اللغة بتتغير من بياناتي ← التفضيلات، والاختيار بيتخزن على الجهاز.
لو لقيت تمرين غلط في المكتبة، ابعت لمدربك اسم التمرين والغلط اللي فيه.
مسودة: المحتوى ده محتاج مراجعة قبل النشر.',
   'FIT CLUB connects you with your coach. Anything about your training or your meals goes through the chat with him.
Your membership renews from the memberships list, and payment is with your coach or the gym.
A credit is one session you hold with your coach, and it shows on your membership.
The language is changed in My details, under preferences, and the choice is kept on this device.
If something in the exercise library looks wrong, message your coach with the exercise name and what is wrong.
Draft: this content needs review before release.',
   false),
  ('terms',
   'الشروط والأحكام',
   'Terms and conditions',
   'التطبيق بيوصلك بمدربك. المدرب هو اللي بيحدد التمرين والأرقام، والتطبيق بيوصّلها لك.
الاشتراك بيتدفع للمدرب أو للجيم. التطبيق بيسجل حالة الاشتراك، مش بيحصّل الفلوس.
السعرات والماكروز اقتراح من التطبيق لحد ما مدربك يعتمدها.
التمرين مسؤوليتك: وقّف لو حسيت بألم، والتطبيق مش بديل عن الدكتور.
أي استرجاع بيتفق عليه مع مدربك، والتطبيق مش بيتعامل فيه.
مسودة: المحتوى ده محتاج مراجعة قانونية قبل النشر.',
   'FIT CLUB connects you with your coach. He sets the training and the numbers; the app carries them to you.
Your membership is paid to your coach or the gym. The app records the state of the membership, it does not take the money.
Calories and macros are the app''s suggestion until your coach approves them.
Training is your responsibility: stop if something hurts, and the app is not a substitute for a doctor.
Refunds are agreed with your coach; the app does not handle them.
Draft: this content needs legal review before release.',
   false),
  ('privacy',
   'سياسة الخصوصية',
   'Privacy policy',
   'بنحفظ اللي انت بتديه: اسمك، موبايلك، إجابات الاستبيان، واللي بتسجله في التمرين والأكل.
بياناتك على سيرفر التطبيق ومربوطة بحسابك، ومدربك بيشوف الجزء اللي يخص تمرينك.
مش بنبيع بياناتك ومش بنشاركها مع حد تاني.
الصور والفيديوهات اللي بتبعتها لمراجعة الأداء بيشوفها مدربك.
مسح بيانات الجهاز بيمسح الجلسة والتفضيلات المحلية بس، ومش بيمسح حاجة على السيرفر.
تقدر تطلب من مدربك أو الدعم مسح حسابك.
مسودة: المحتوى ده محتاج مراجعة قبل النشر.',
   'We keep what you give us: your name, your phone, your questionnaire answers, and what you log in training and meals.
Your data lives on the app''s server, tied to your account. Your coach sees the part that belongs to your training.
We do not sell your data and we do not share it with anyone else.
Photos and clips you send for a form check are seen by your coach.
Clearing this device''s data clears the session and the local choices only; it deletes nothing on the server.
You can ask your coach or support to delete your account.
Draft: this content needs review before release.',
   false)
on conflict (slug) do nothing;
