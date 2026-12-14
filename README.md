# FIT CLUB — تطبيق الجيم والمدرب

تطبيق Flutter بواجهة عربية وإنجليزية، والباك إند Supabase. المدرب هو من يكتب الخطة، والعميل يقرأها ويسجّل تمرينه.

## التشغيل

```bash
cd app
flutter pub get
flutter run --dart-define=SUPABASE_URL=https://<project>.supabase.co \
            --dart-define=SUPABASE_ANON_KEY=<publishable key>
```

المفتاح لا يُكتب في الكود ولا يُرفع على git. من غير القيمتين يشتغل التطبيق في وضع العرض (demo) وكل شاشة بتقول إن مفيش حاجة اتسجلت.

```bash
flutter test        # 117 اختبار: كل الشاشات كـ golden renders + اختبارات الوحدة
flutter analyze     # صفر ملاحظات، بقواعد lints مشددة
```

## مكان كل ملف

| الملف / المجلد | مكانه في مشروعك |
| --- | --- |
| `app/` | مجلد تطبيق Flutter كما هو |
| `app/lib/core/` | الأساس المشترك: الألوان، الخطوط، الأخطاء، الـ Result، الـ controllers، الـ routes |
| `app/lib/features/<الميزة>/domain` | الكيانات والمستودعات وحالات الاستخدام (مفيش Flutter ولا Supabase هنا) |
| `app/lib/features/<الميزة>/data` | مصدر البيانات من Supabase وتنفيذ المستودع |
| `app/lib/features/<الميزة>/presentation` | الشاشات والـ controller |
| `app/assets/images/` | رسوماتك أنت، ومفيش صور ستوك. التفاصيل في `CREDITS.md` |
| `app/assets/fonts/` | الخطوط المستخدمة في الواجهة |
| `app/test/goldens/` | صورة كل شاشة من شجرة الـ widgets الحقيقية |
| `supabase/schema.sql` | المخطط كامل: الجداول، الدوال، الـ RLS، البذور |
| `supabase/12-…` إلى `supabase/17-…` | تعديلات لاحقة، كل ملف آمن لو اتشغل أكتر من مرة |
| `supabase/17-client-goal-profiles.sql` | **آخر ملف مطلوب**: جدول إجابات الاستبيان + عمود الـ MET للسعرات |

## قاعدة البيانات

1. شغّل `supabase/schema.sql` مرة واحدة.
2. بعده شغّل ملفات `12` إلى `17` بالترتيب. كلها `if not exists` و`create or replace`، فتأمين التشغيل تاني.
3. `13-meals.sql` و`14-exercise-media.sql` مكتوبين لكن **لم يُجرّبوا على مشروعك** بعد.
4. حسابات العرض (`coach1@demo.local` وغيرها) موجودة في البذور. لازم تتمسح من المشروع الحقيقي قبل الإطلاق، وكلمة سرها موجودة في الملف، فالريبو يفضل private لحد ما تتمسح.

## المعمارية

- Feature-first مع Clean Architecture: الاعتماديات كلها للداخل. الـ `domain` مفيهوش Flutter ولا Supabase، والـ `presentation` مبيستوردش أي حاجة من الـ `data`.
- الحالة: `ChangeNotifier` + `InheritedNotifier` بدون أي package خارجي.
- خطأ واحد في التطبيق كله: `AppException`، والـ `Result` في حالات الاستخدام.
- كل الاستعلامات بتختار أعمدة بالاسم، مفيش `select('*')` في المشروع.
- السعرات بتتحسب بنفس طريقة openGym: MET × الوزن بالكيلو × الساعات، ناقص MET واحد للراحة، وده في `app/lib/features/home/domain/energy_estimate.dart`.

## اللي لسه ناقص

- شاشة قائمة عملاء المدرب (البيانات جاهزة، الشاشة محتاجة تصميمك).
- شاشات: MEMBERSHIPS، الأهداف (اقتراح/موافقة)، FORM CHECK، وCheckout.
- ترجمة نصوص الواجهة العربية (91 نص لسه جوه الويدجتس، و108 مفاتيح في ARB).
- ملف SQL واحد شامل، واختبار تحقق قصير بعد ما تشغل الـ 17.
