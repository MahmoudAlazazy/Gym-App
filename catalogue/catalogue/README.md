# FIT CLUB — Exercise Catalogue

مرحبًا بك في كتالوج التمارين الخاص بتطبيق **FIT CLUB**.

يحتوي هذا المجلد على قاعدة بيانات التمارين التي يعتمد عليها التطبيق. يتم تخزين كل تمرين في ملف JSON مستقل، بحيث يسهل إضافة التمارين وتحديثها وتصحيح بياناتها دون الحاجة إلى تعديل الكود الأساسي للتطبيق.

أي تعديل يتم اعتماده ودمجه في هذا الكتالوج يمكن أن يظهر في الإصدارات القادمة من FIT CLUB.

## 📂 Project Structure

| Path | Description |
|---|---|
| `exercises/<id>.json` | بيانات كل تمرين باللغة الإنجليزية. |
| `i18n/<lang>.json` | الترجمات الخاصة بأسماء التمارين والأوصاف والتعليمات. |
| `media/still/<id>.webp` | الصور الثابتة الخاصة بالتمارين. |
| `media/clip/<id>.mp4` | الرسوم المتحركة والفيديوهات التوضيحية للتمارين. |
| `browse/` | صفحات استعراض التمارين، يتم إنشاؤها تلقائيًا. |

## 🏋️ Exercise Data Structure

كل تمرين له معرف (ID) ثابت وفريد لا يتغير، ويُستخدم لربط بيانات التمرين بالجداول التدريبية وسجلات المستخدمين.

**Important:** لا تقم بتغيير أو إعادة استخدام أو حذف أي ID موجود، حتى لا تتأثر ارتباطات التمارين داخل التطبيق.

### Example Exercise

```json
{
  "id": "0025",
  "name": "barbell bench press",
  "bodyPart": "chest",
  "equipment": "barbell",
  "target": "pectorals",
  "secondaryMuscles": ["triceps", "shoulders"],
  "category": "strength",
  "description": "The classic flat-bench press. Builds the chest, front shoulders and triceps.",
  "instructions": [
    "Lie on a flat bench with your eyes under the bar and your feet flat on the floor.",
    "Grip the bar slightly wider than shoulder width.",
    "Lower the bar toward your chest with control.",
    "Press the bar upward until your arms are extended."
  ]
}
```

## 📝 Exercise Fields

- **id:** معرف التمرين الفريد والثابت.
- **name:** اسم التمرين، ويُكتب بأحرف صغيرة باللغة الإنجليزية.
- **bodyPart:** الجزء المستهدف من الجسم.
- **equipment:** المعدات المستخدمة.
- **target:** العضلة الأساسية المستهدفة.
- **secondaryMuscles:** العضلات الثانوية المشاركة.
- **category:** تصنيف التمرين.
- **description:** وصف مختصر يوضح طبيعة التمرين والعضلات المستهدفة.
- **instructions:** خطوات أداء التمرين، ويفضل أن تتراوح بين 4 و7 خطوات واضحة.

### Optional Fields

- `hold`: للتمارين التي تعتمد على الثبات، مثل Plank.
- `side`: للتمارين التي تُؤدى على جانب واحد في كل مرة.
- `assisted`: للتمارين التي تعتمد على المساعدة في رفع وزن الجسم.
- `track`: لتسجيل المسافة في تمارين مثل Sprint وSled Push.
- `needs`: للمعدات الإضافية المطلوبة.
- `machineKind`: لتحديد نوع الجهاز المستخدم.
- `muscleMap`: لتحديد العضلات بدقة على خريطة الجسم.
- `femaleVariant` / `variantOf`: لربط نسخ التمارين المعروضة على جسم أنثوي.
- `textSource`: لتحديد مصدر البيانات الأصلية.

يجب الالتزام بالقيم المعتمدة داخل ملف التحقق الخاص بالكتالوج عند إضافة أي بيانات جديدة.

## 🌍 Localization & Translations

يدعم FIT CLUB تعدد اللغات، ويمكن إضافة الترجمات داخل مجلد:

`i18n/`

يتم إنشاء ملف مستقل لكل لغة، وتُربط الترجمات بمعرف التمرين.

### Supported Languages

- Arabic (`ar`)
- English (`en`)
- German (`de`)
- French (`fr`)
- Spanish (`es`)
- Portuguese (`pt`)
- Italian (`it`)
- Turkish (`tr`)
- Russian (`ru`)
- Chinese (`zh`)
- Japanese (`ja`)
- Korean (`ko`)
- Persian (`fa`)
- Hindi (`hi`)

### Translation Example

```json
{
  "0025": {
    "name": "تمرين ضغط الصدر بالبار",
    "description": "تمرين أساسي لتقوية عضلات الصدر والأكتاف الأمامية والترايسبس.",
    "instructions": [
      "استلقِ على مقعد مستوٍ وثبّت قدميك على الأرض.",
      "أمسك البار بعرض أكبر قليلًا من عرض الكتفين.",
      "أنزل البار باتجاه صدرك بتحكم.",
      "ادفع البار إلى الأعلى حتى تمد ذراعيك."
    ]
  }
}
```

إذا لم تتوفر ترجمة لتمرين معين، يمكن للتطبيق استخدام النص الإنجليزي كبديل.

## ⚙️ Catalogue Validation

يجب التأكد من صحة بيانات التمارين قبل دمج أي تعديلات.

إذا كان المشروع يستخدم Node.js للتحقق من الكتالوج، يمكن تشغيل:

```bash
node scripts/catalogue/validate.mjs
```

للتأكد من صحة جميع بيانات التمارين.

ولإعادة إنشاء ملفات البيانات وصفحات التصفح:

```bash
node scripts/catalogue/build.mjs
```

**ملاحظة:** يجب التأكد من وجود هذه السكربتات في المشروع قبل تشغيل الأوامر.

## 🔒 Data Integrity & Guidelines

1. يجب أن يكون لكل تمرين ID فريد وثابت.
2. لا تحذف التمارين التي ترتبط بها سجلات أو جداول تدريبية.
3. استخدم أسماء واضحة وموحدة للتمارين.
4. تأكد من صحة العضلات المستهدفة والمعدات المطلوبة.
5. اكتب تعليمات قصيرة ودقيقة لأداء كل تمرين.
6. لا تضف ترجمات آلية دون مراجعتها.
7. حافظ على حقوق ملكية الصور والرسوم المتحركة والتزم بتراخيصها.
8. لا تقدم معلومات علاجية أو ادعاءات طبية ضمن وصف التمارين.

## 🎯 Integration with FIT CLUB

يُستخدم Exercise Catalogue كمصدر لبيانات التمارين داخل FIT CLUB، ويمكن الاستفادة منه في:

- Exercise Library — مكتبة التمارين.
- Workout Builder — إنشاء الجداول التدريبية.
- Workout Plans — الخطط والبرامج التدريبية.
- Exercise Details — تفاصيل التمرين.
- Target Muscle Map — خريطة العضلات المستهدفة.
- Workout History — سجل التمارين والأداء.
- Multi-language Support — دعم اللغات المتعددة.

---

**FIT CLUB — Train Smart. Stay Strong.**