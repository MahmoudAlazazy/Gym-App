-- The pages are written as Markdown so an admin can shape them: a heading, bold
-- leads, bullet lists, links. The app renders it with its own theme.
update api.content_pages set body_ar = $md$## التطبيق ده إيه

التطبيق بيوصلك بمدربك، والمدرب هو اللي بيحدد التمرين والأرقام.

- **الاشتراك** بيتدفع للمدرب أو للجيم، والتطبيق بيسجل الحالة بس.
- **الأرقام** (سعرات وماكروز) اقتراح من التطبيق لحد ما مدربك يعتمدها.
- **التمرين** مسؤوليتك: وقّف لو حسيت بألم، والتطبيق مش بديل عن الدكتور.
- **الاسترجاع** بيتفق عليه مع مدربك، والتطبيق مش بيتعامل فيه.

## محتاج مراجعة

الصفحة دي مسودة، ومحتاجة مراجعة قانونية قبل النشر.$md$, body_en = $md$## What this app is

FIT CLUB connects you with your coach. He sets the training and the numbers; the app carries them to you.

- **Your membership** is paid to your coach or the gym. The app records the state.
- **The numbers** (calories and macros) are the app's suggestion until your coach approves them.
- **Training** is your responsibility: stop if something hurts, and the app is not a substitute for a doctor.
- **Refunds** are agreed with your coach; the app does not handle them.

## Needs review

This page is a draft and needs legal review before release.$md$ where slug = 'terms';

update api.content_pages set body_ar = $md$## بنجمع إيه

بنجمع اللي انت بتديه بنفسك، ومفيش جمع من بره التطبيق.

- **بياناتك**: الاسم، الموبايل، إجابات الاستبيان.
- **تسجيلاتك**: التمارين، الأكل، والمية.
- **صور وفيديوهات مراجعة الأداء** اللي بتبعتها لمدربك.

## مين بيشوفها

- **مدربك** بيشوف الجزء اللي يخص تمرينك.
- **مش بنبيع بياناتك** ومش بنشاركها مع حد تاني.

## مسح البيانات

- **مسح بيانات الجهاز** بيمسح الجلسة والتفضيلات المحلية بس.
- **مفيش حاجة على السيرفر** بتتمسح بالخطوة دي.

## محتاج مراجعة

الصفحة دي مسودة، ومحتاجة مراجعة قبل النشر.$md$, body_en = $md$## What we collect

We keep what you give us yourself. Nothing is collected from outside the app.

- **Your details**: name, phone, questionnaire answers.
- **What you log**: workouts, meals and water.
- **Form-check photos and clips** you send to your coach.

## Who sees it

- **Your coach** sees the part that belongs to your training.
- **We do not sell your data** and we do not share it with anyone else.

## Clearing data

- **Clearing this device** removes the session and the local choices only.
- **Nothing on the server** is deleted by that step.

## Needs review

This page is a draft and needs review before release.$md$ where slug = 'privacy';

update api.content_pages set body_ar = $md$## المشاكل الشائعة

- **الاشتراك بيتجدد إزاي؟** من صفحة العضويات، والدفع مع مدربك أو الجيم.
- **الكريدت إيه؟** جلسة عند مدربك، وبتظهر في صفحة اشتراكك.
- **أغيّر اللغة منين؟** من بياناتي ← التفضيلات، والاختيار بيتخزن على الجهاز.
- **حاجة غلط في مكتبة التمارين؟** ابعت لمدربك اسم التمرين والغلط اللي فيه.

## تكلم مع مين

أي حاجة تخص تمرينك أو أكلك، كلّم مدربك من الشات.

## محتاج مراجعة

الصفحة دي مسودة، ومحتاجة مراجعة قبل النشر.$md$, body_en = $md$## Common questions

- **How does my membership renew?** From the memberships list. Payment is with your coach or the gym.
- **What is a credit?** One session you hold with your coach. It shows on your membership.
- **Where do I change the language?** In My details, under preferences. The choice is kept on this device.
- **Something wrong in the exercise library?** Message your coach with the exercise name and what is wrong.

## Who to talk to

Anything about your training or your meals goes to your coach in the chat.

## Needs review

This page is a draft and needs review before release.$md$ where slug = 'support';
