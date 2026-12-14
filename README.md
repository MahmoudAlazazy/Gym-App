# FIT CLUB — تطبيق الجيم والمدرب

تطبيق Flutter بواجهة عربية وإنجليزية، والباك إند Supabase. المدرب هو من يكتب الخطة، والعميل يقرأها ويسجّل تمرينه.

**حالة المشروع: شغّال ومبني، وفيه حاجات لسه ناقصة ومكتوبة تحت بصراحة.** كل بند مشطوب في القائمة تحت اتجرّب فعلاً، وكل بند مش مشطوب لسه ما اتعملش.

## التشغيل

```bash
cd app
flutter pub get
flutter gen-l10n          # مرة واحدة بعد أي تعديل في ملفات الترجمة
flutter run --dart-define=SUPABASE_URL=https://<project>.supabase.co \
            --dart-define=SUPABASE_ANON_KEY=<publishable key>
```

المفتاح مش مكتوب في الكود ولا بيروح git. من غير القيمتين التطبيق يشتغل في وضع العرض (demo) وكل شاشة بتقول إن مفيش حاجة اتسجلت.

```bash
flutter test       # 125 اختبار: صور لكل شاشة من شجرة الويدجتس + اختبارات الوحدة
flutter analyze    # صفر ملاحظات، بقواعد lints مشددة
```

لو الـ IDE لسه بيشتكي من `app_localizations.dart` بعد `pub get`: شغّل `flutter gen-l10n`، وبعدها اعمل restart للـ analyzer. الملفات المولّدة موجودة في الريبو أصلاً في `app/lib/l10n/generated/`، فعادة `pub get` لوحده كفاية.

## مكان كل ملف

| الملف / المجلد | مكانه في مشروعك |
| --- | --- |
| `app/` | مجلد تطبيق Flutter |
| `app/lib/core/` | الأساس المشترك: الألوان، الخطوط، الأخطاء، الـ Result، الـ controllers، الـ routes |
| `app/lib/features/<الميزة>/domain` | الكيانات والمستودعات وحالات الاستخدام (مفيش Flutter ولا Supabase هنا) |
| `app/lib/features/<الميزة>/data` | مصدر البيانات من Supabase وتنفيذ المستودع |
| `app/lib/features/<الميزة>/presentation` | الشاشات والـ controller |
| `app/lib/l10n/` | ملفات الترجمة `app_en.arb` و`app_ar.arb`، والمولّد في `generated/` |
| `app/assets/images/` | رسوماتك أنت، مفيش صور ستوك. التفاصيل في `CREDITS.md` |
| `app/assets/branding/` | أيقونة التطبيق: رسمتك + نسخة 512 للمتجر + الـ monochrome |
| `app/android/app/src/main/res/` | أيقونات الأندرويد بكل المقاسات + `ic_launcher.xml` للـ adaptive icon |
| `app/test/goldens/` | صورة كل شاشة من شجرة الـ widgets الحقيقية |
| `app/tool/make_icons.py` | يولّد كل مقاسات الأيقونة من رسمتك |
| `coach/` | تطبيق المدرب: مشروع Flutter مستقل جنب `app/`، ليه `pubspec.yaml` و`l10n.yaml` بتوعه |
| `coach/lib/` | نفس تقسيمة `app/lib/`: `core/` و`features/<الميزة>/{domain,data,presentation}` |
| `coach/test/goldens/` | صورة كل شاشة عند المدرب من شجرة الـ widgets الحقيقية |
| `coach/env.json` | مش في الريبو: بيتعمل من `coach/env.example.json` زي `app/env.json` |
| `admin/` | لوحة التحكم: Vite + React، مشروع تالت مستقل |
| `supabase/` | ملفات SQL بالترتيب |

## قاعدة البيانات: بالترتيب

1. `supabase/schema.sql` — المخطط كامل: الجداول، الدوال، الـ RLS، البذور.
2. `12-catalogue-ar.sql` — الترجمة العربية للكتالوج.
3. `13-meals.sql` — الوجبات وأهداف التغذية. اتعاد كتابته: بيعدّل `meal_photos` الموجود بدل ما يعمل `create table`، بيوسّع `coach_id` ليكون nullable، وبيعمل باكت `meals` وسياساته. آمن لو اتشغّل مرتين، وفيه فحص قبل الـ commit. **لسه ما اتشغّلش على مشروعك.**
4. `14-exercise-media.sql` — وسائط التمارين. **ما اتشغّلش.**
5. `15-fix-signup-role.sql` — التسجيل ما يقدرش يختار دوره.
6. `16-coach-applications.sql` — طلبات المدربين والموافقة.
7. `fix-program-policy.sql` — قراءة العميل لبرنامجه.
8. `18-delta-goal-profile-and-met.sql` — **مهم**: جدول إجابات الاستبيان، عمود السعرات، اسم المدرب، أعمدة الخطة. آمن لو اتشغّل مرتين.
9. `19-form-check-clips.sql` — باكت الفيديوهات (`clips`) وسياساته.
10. `20-subscription-receipts.sql` — إيصال التحويل: أعمدة الإيصال والمراجعة على `subscriptions`، وحالة `rejected`، وباكت `receipts`، ودالة واحدة للموافقة `review_subscription`. **لسه ما اتشغّلش على مشروعك.**
11. `22-clip-watched.sql` — عمود `watched_at` على `workout_clips` وسياسة إن المدرب يعلّم الكليب إنه اتشاف. **لسه ما اتشغّلش.**
12. `21-realtime-chat.sql` — بيضيف `chat_messages` لـ `supabase_realtime` عشان الشات يوصلك وأنت فاتح الشاشة. من غيره الشات بيشتغل بالقراءة عند الفتح بس، وده اللي كان بيحصل قبل كده. **لسه ما اتشغّلش.**

`17-client-goal-profiles.sql` هو نفس محتوى الجزء الأول من 18، مش محتاج تشغّله لو شغّلت 18.

**حسابات العرض** (`coach1@demo.local` وغيرها) اتعملت بكلمة سر مولّدة وقت التشغيل ومش موجودة في أي ملف. لو محتاج تدخل بحساب منهم، حدّد له باسورد من Supabase Dashboard ← Authentication ← Users، وامسح الأربعة قبل الإطلاق.

## اللي خلص واتجرّب

- ~~البناء والتشغيل: `flutter pub get` و`flutter analyze` نضيفين، و132 اختبار بيعدّوا.~~
- ~~صورة لكل شاشة (golden) من شجرة الويدجتس الحقيقية، محفوظة في الريبو.~~
- ~~الـ Clean Architecture: `domain` مفيهوش Flutter ولا Supabase، والـ `presentation` مبيستوردش `data`، وكل شاشة بتكلّم use case.~~
- ~~طبقات البيانات: الحساب، الاستبيان، الرئيسية، الخطة، عملاء المدرب، العضويات، الحقوق، FORM CHECK، طلب المدرب، الكتالوج، التمارين، الوجبات.~~
- ~~الاستبيان في جدول لوحده (`client_goal_profiles`) بتاريخ كامل، والمدرب بيقرأ أحدث إجابة.~~
- ~~السعرات بتتحسب من اللي اتسجّل فعلاً، بنفس طريقة openGym (MET × الوزن × الوقت).~~
- ~~الأسعار بالجنيه من الوحدات الصغرى، والتنسيق عند الواجهة بس.~~
- ~~شاشات: الدخول، التسجيل، اختيار نوع الحساب، الاستبيان (3 خطوات)، السبلايش، المدربين، بروفايل المدرب، طلب الانضمام كمدرب (3 خطوات بإيصال التحويل)، الرئيسية، YOUR PLAN، PUSH DAY، بناء التمرين، أسبوع البرنامج، سجل التمرين، MEAL CHECK-IN، سجل الوجبات، MEMBERSHIPS، Checkout، FORM CHECK، قائمة عملاء المدرب، تفاصيل العميل، الحقوق، الأهداف.~~
- ~~أيقونة التطبيق من رسمتك، بكل المقاسات + adaptive + monochrome + 512 للمتجر.~~
- ~~التبديل بين العربي والإنجليزي محفوظ على الجهاز.~~
- ~~أهداف التغذية: التطبيق بيحسب اقتراح من الوزن والهدف وعدد أيام التمرين (دالة واحدة في `domain`، ومعاها 6 اختبارات)، والشاشة بتوري المدرب المدخلات والمعادلة قبل الرقم، والمدرب يوافق أو يعدّل. مفيش هدف فعّال قبل الموافقة.~~
- ~~الاشتراك بإيصال التحويل: اختيار الباقة ← شاشة تأكيد بالمبلغ والمدة وخطوات مكتوبة ← رفع صورة الإيصال ومعاينتها وتغييرها ← إرسال. بيرفع على باكت `receipts` ويكتب صف `pending` بـ `receipt_path`، والشاشة بتقول "مستني المراجعة" ومش بتقول إنه عضو. اختيار الإيصال واحد للاتنين: نفس الويدجت في تسجيل المدرب وفي الاشتراك.~~
- ~~نصوص الواجهة العربية: كل عناوين الشاشات والأزرار واللابلز والرسائل بقت من `app_ar.arb` (٢٣٦ مفتاح).~~
- ~~اختبارات: 137 اختبار و`flutter analyze` نضيف.~~

## اللي لسه ناقص

- **اللي لسه إنجليزي في الواجهة العربية**: بيانات الديمو بس، مش نصوص الواجهة. أسماء البرامج في البيانات التجريبية (Push Day, Pull Day, Legs, Full Body, Rest Day) وكارت المدرب التجريبي (الاسم والتقييم والسعر). النصوص الحقيقية بتيجي من قاعدة البيانات (الكتالوج عنده `name_ar`)، فلما تبقى البيانات عربية تتعرّب معاها. عناوين الشاشات العربية بتترسم بخط Cairo لأن خط العنوان الإنجليزي لاتيني بس.
- **`13-meals.sql` لسه ما اتشغّلش**: الملف مكتوب وجاهز وآمن للتشغيل مرتين، لكن ما اتجرّبش على مشروعك، فمش هقول إنه شغال لحد ما تشغّله وتبعتلي النتيجة.
- **`14-exercise-media.sql` لسه ما اتشغّلش.**
- **الملاحة لشاشات المدرب**: `ProgramWeekScreen` و`WorkoutBuilderScreen` و`SessionLogScreen` موجودين وبيرندروا في الـ goldens، لكن مفيش route بيوصلهم من التطبيق.
- **مراجعة الأداء (FORM CHECK)**: العميل بيصوّر من الكاميرا جوه التطبيق أو بيختار كليب من الموبايل، بيكتب اسم التمرين وملاحظة، والتطبيق بيرفع الفيديو على باكت خاص. لو رفع الفيديو نجح وكتابة الصف فشلت، زرار المحاولة تاني بيستخدم الملف المرفوع ومش بيرفع تاني، فالكليب الواحد مستحيل يبقى صفّين. المدرب بيشوف كليبات كل عميل في صفحته، بيلعبها من لينك موقّع مؤقت، وبيتعلّم إنها اتشافت. الكليب اللي ملفه اتمسح بيفضل في القايمة ومكتوب جنبه إن الملف مش موجود، عشان ما نضيّعش إن العميل بعته. محتاج `19-form-check-clips.sql` و`22-clip-watched.sql` يتشغّلوا الأول.
- **بوابة الدفع**: متأجلة لحد ما يفتح حساب تاجر على **فوري**. الاشتراك دلوقتي بيتحقق منه بني آدم بيبص على إيصال التحويل، ومفيش أي كارت ولا تحصيل أوتوماتيك. أعمدة `paymob_order_id` و`paymob_transaction_id` في الجدول أسماء قديمة من السكافولد وبتفضل زي ما هي: مش بنلمسها لأن المشروع شغّال ومفيش فايدة من ترحيل دلوقتي، وبتتعمّم لما التكامل الحقيقي يتكتب. Checkout لسه واجهة بس ومفيش أي مبلغ بيتحسب.
- **وسائط التمارين**: موقوفة لحد ما يبعت الـ GIFs. الكتالوج والـ muscle map شغالين من غير صور.
- **الإشعارات على شاشة الموبايل**: القايمة والعدّاد والقرارات (قبول/رفض طلب المدرب، قبول/رفض إيصال الاشتراك) بتتقرأ من جدول `notifications` وبتتحدّث لايف والتطبيق فاتح. **إشعار النظام والتطبيق فاتح شغال**: لما صف جديد يوصل والتطبيق مفتوح، الموبايل بيطلّع إشعار من التطبيق نفسه، بالعربي لو لغته عربي، مرة واحدة للصف الواحد، والقايمة اللي على الشاشة مش بتتعاد كإشعارات. **إذن الإشعارات بيتطلب في اللحظة اللي ليها معنى**: بعد ما يبعت طلب الانضمام كمدرب أو يبعت إيصال الاشتراك، مش أول ما يفتح التطبيق. لو رفض الإذن، القرارات لسه بتوصل في القايمة والعدّاد ومفيش حاجة بتقف. **الإشعار اللي بيوصل والموبايل مقفول لسه مش شغال**: محتاج Firebase، ومحتاج `google-services.json` من حسابه، ومش هنكتب نص Firebase قبل ما الملف ده يبقى معانا. **ملاحظة مهمة لموبايلات شاومي وأوبو وفيفو وهواوي**: نظامهم بيقفل التطبيقات في الخلفية، فالإشعار ممكن يتأخر أو ما يوصلش خالص. الحل إنك تسمح للتطبيق بالتشغيل التلقائي (Autostart) وتشيله من تحسين البطارية من إعدادات الموبايل، وإلا الإشعار بيبان لما تفتح التطبيق بس. **على الآيفون**: مفيش إشعارات بدون حساب Apple Developer مدفوع ومفتاح APNs، فمفيش داعي تستناها على الآيفون دلوقتي.
- **AI coach**: اتلغى بقراره، مفيش أي كود ليه.
- **قياس أداء حقيقي**: حجم APK النهائي وبروفايل الكتالوج عند 1,322 صف لسه ما اتقاسوش (مفيش Android SDK في بيئة البناء).

## الاسم والنشر على المتجر

- **معرّف التطبيق**: `com.mahmoudalazazy.fitclub` (الـ `namespace` والـ `applicationId` في `app/android/app/build.gradle`). مش `com.example`، وجوجل بلاي بيرفضه. متغيّروش بعد أول رفع: المتجر بيعتبره تطبيق تاني.
- **مفيش مجلد `ios/` في المشروع**، فمفيش bundle id يتغيّر دلوقتي. لو اتضاف بعدين، bundle id يبقى `com.mahmoudalazazy.fitclub` كمان.
- **توقيع النسخة النهائية**: بيقرا من `app/android/key.properties`، والملف ده مش في الريبو ومش المفروض يكون. لو مش موجود، بناء الـ release بيفشل برسالة بتقول الأمر اللي تعمله، ومش بيوقّع بمفتاح الديباج في السر.
- **تعمل المفتاح مرة واحدة**، من جوه `app/`:

```bash
keytool -genkey -v -keystore ~/fitclub-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias fitclub
```

keytool هيسألك: كلمة سر المخزن، إعادة كتابتها، الاسم الأول والاسم الأخير، الوحدة، المنظمة، المدينة، المحافظة، كود الدولة (اكتب `EG`)، وبعدها تأكيد. الاسم اللي بتكتبه بيظهر في الشهادة بس.

بعدها اكتب `app/android/key.properties`:

```
storePassword=<كلمة السر اللي كتبتها>
keyPassword=<نفس كلمة السر>
keyAlias=fitclub
storeFile=/المسار/الكامل/fitclub-upload.jks
```

`key.properties` و`*.jks` و`*.keystore` مستثنيين في `app/android/.gitignore`، فمش هيتعملهم commit. احتفظ بالملف وكلمتين السر في مكان آمن: لو ضاعوا، التطبيق مش هينفع يتحدّث على نفس الصفحة تاني.

## المعمارية

- Feature-first مع Clean Architecture: الاعتماديات كلها للداخل.
- الحالة: `ChangeNotifier` + `InheritedNotifier` بدون أي package خارجي.
- خطأ واحد في التطبيق كله: `AppException`، والـ `Result` في حالات الاستخدام.
- كل الاستعلامات بتختار أعمدة بالاسم، مفيش `select('*')`.
- الألوان كلها من `AppColors`، مفيش hex في الشاشات (60 قيمة متبقية للـ gradients بس).

## Accounts from the Supabase era

The apps' accounts are served by the API now (`/api/v1/auth/*`). Accounts that
were created in Supabase Auth before that are **not** carried over: their
password hashes stayed in Supabase and were not imported, because everything
there was demo data and three of the user's own test logins. Anyone who needs one
of those test logins can recreate it through the API in a minute
(`POST /api/v1/auth/register`, then sign in); nothing else was lost.

If real users ever register on Supabase before launch, that changes: the import
becomes worth doing, and it needs the project's postgres password or a
service_role key, asked for deliberately and once. The hashes are bcrypt `$2a$`
at cost 10 on both sides, so an imported hash would need no rehash on first
login.

## Building each app: API or Supabase

Both apps now default to the deployed API (`https://fitclub-api-9nnt.onrender.com`)
for the surfaces that moved, so a plain build is the API build:

    flutter build apk --release          # app/     -> API by default
    flutter build apk --release          # coach/   -> API by default

To point at another API, or to force the old Supabase path for one screen's data,
pass the base URL at build time:

    flutter run --dart-define=API_BASE_URL=https://staging.example.com

Leaving `API_BASE_URL` unset is the API build. There is no flag that turns the API
off; the Supabase data sources remain in the tree as the fallback for the screens
that have not moved yet, and they are selected per repository, not by a global
switch. Which screens are on which authority is listed in `backend/COVERAGE.md`.

## Email delivery: what is off, why, and what turns it on

Email confirmation is **off**. Registration works end to end without the code: an
account is created already active, the API returns a session, and the app goes
straight in. Nobody is stuck at signup.

That is a decision, not an oversight. The OTP mail cannot be sent from the host
the API runs on today, and two providers were tried and are closed:

**SMTP is blocked at the host.** The API runs on Render's free tier, which blocks
the SMTP ports. An app password for the mailbox exists in the vault and is
useless there: it can only speak SMTP. This rules out every SMTP provider at
once, including the Gmail app password.

**Brevo: blocked on phone verification.** Brevo refuses to create an API key
until the account's phone is verified, and its panel only offers an SMS or a
voice call to that number. Neither arrived for an Egyptian number (+20 ...).
Without an API key there is nothing to call. This is Brevo's rule, not a setting
we can turn off.

**Gmail API over HTTPS: blocked on the Google sign-in.** The mailbox the mail
should come from, malazazy101@gmail.com, signs in to Google with Google itself
(passkey / "sign in with Google"), so there is no password to store in the vault
and no password sign-in to drive an OAuth client setup. No Google Cloud project
exists for this work yet, so nothing was created there either.

### What will turn confirmation on

One of these, then a short, known sequence:

1. **A domain.** With a domain the sender can be verified by DNS instead of a
   phone, which is what both blocked routes actually wanted, and a transactional
   provider can be used over HTTPS.
2. **A provider that will verify an Egyptian number**, or an account whose phone
   can receive the code.

Then, in order: create the provider key, put the secrets in the vault, set the
API's mail environment on Render, redeploy, send one real message to a mailbox
someone can open and read it in, and only after that flip email confirmation on
for registration. A 200 from the send call is not proof; a delivered message is.


### The plan for when the domain exists

Cloudflare is issuing the domain. With it, the provider is **Resend**, not Brevo:
Resend issues an API key with no phone verification, which is exactly the step
that stopped Brevo and the Gmail route.

What the domain needs, in DNS:

| Record | Name | Purpose |
| --- | --- | --- |
| TXT | `send.<domain>` (or the subdomain Resend shows) | **SPF**: authorises Resend to send for the domain |
| TXT | `resend._domainkey.<domain>` | **DKIM**: the public key Resend signs with, copied exactly as Resend shows it |

Resend shows both records with their exact names and values in its Domains page
once the domain is added; copy them from there rather than from memory, and wait
for both to read verified.

Then the sequence, which should be about ten minutes:

1. Create the Resend API key, put it in the vault, and set the API's mail
   environment on Render (`RESEND_API_KEY`, and the from-address on the new
   domain), then redeploy.
2. Send one real message to a mailbox someone can open and read, and confirm it
   arrived rather than trusting a 200.
3. Re-enable confirmation with the one switch that controls it, and register one
   account end to end with the code.

### The ceiling to keep in mind

A free Gmail mailbox sends roughly 500 messages a day. That is fine for the
current volume and is the ceiling until a domain exists, at which point the limit
belongs to the provider rather than a personal mailbox.
