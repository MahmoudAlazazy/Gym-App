import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'فت كلوب';

  @override
  String get navHome => 'الرئيسية';

  @override
  String get navPlan => 'خطتي';

  @override
  String get navExercises => 'التمارين';

  @override
  String get navProfile => 'حسابي';

  @override
  String get commonCancel => 'إلغاء';

  @override
  String get commonSave => 'حفظ';

  @override
  String get commonDone => 'تم';

  @override
  String get commonRetry => 'حاول تاني';

  @override
  String get demoBadge => 'تجريبي - لم يتم الحفظ';

  @override
  String get demoFinishNote => 'وضع تجريبي: لم يتم حفظ أي شيء.';

  @override
  String get exercisesTitle => 'التمارين';

  @override
  String get exercisesSearch => 'ابحث عن تمرين';

  @override
  String get exercisesBodyPart => 'منطقة الجسم';

  @override
  String get exercisesEquipment => 'الأدوات';

  @override
  String get exercisesAny => 'الكل';

  @override
  String get exercisesClear => 'مسح';

  @override
  String get exercisesEmpty => 'لا يوجد تمرين مطابق.';

  @override
  String get exercisesError => 'تعذر تحميل قائمة التمارين.';

  @override
  String exercisesShown(int count) {
    return '$count ظاهر';
  }

  @override
  String get musclesWorked => 'العضلات المستهدفة';

  @override
  String get howToDoIt => 'طريقة الأداء';

  @override
  String get front => 'أمامي';

  @override
  String get back => 'خلفي';

  @override
  String get language => 'اللغة';

  @override
  String get languageEnglish => 'الإنجليزية';

  @override
  String get languageArabic => 'العربية';

  @override
  String get mealCheckIn => 'متابعة الأكل';

  @override
  String get slotBreakfast => 'الفطار';

  @override
  String get slotLunch => 'الغداء';

  @override
  String get slotDinner => 'العشاء';

  @override
  String get slotSnack => 'سناك';

  @override
  String get nothingLogged => 'مفيش حاجة متسجلة';

  @override
  String get addFood => 'أضف أكل';

  @override
  String get addPhoto => 'أضف صورة';

  @override
  String get ownNumbers => 'أرقامك أنت';

  @override
  String get noTargetYet => 'مفيش هدف متحدد';

  @override
  String get noDemoYet => 'مفيش فيديو لسه';

  @override
  String get coachCanUpload => 'المدرب يقدر يرفعلك واحد';

  @override
  String get minimize => 'تصغير';

  @override
  String get tapToPlay => 'اضغط للتشغيل';

  @override
  String get play => 'تشغيل';

  @override
  String get coachPrefix => 'المدرب:';

  @override
  String get mealType => 'نوع الأكلة';

  @override
  String get retake => 'غيّر الصورة';

  @override
  String get notes => 'ملاحظات';

  @override
  String get notesHint => 'غدا بعد التمرين - ٥٥٠ كالوري';

  @override
  String get sendMealToCoach => 'ابعت الأكلة للمدرب';

  @override
  String get addPhotoPrompt => 'ضيف صورة للأكلة';

  @override
  String get changePhoto => 'غيّر الصورة';

  @override
  String get becomeCoachTitle => 'ابقَ مدرب';

  @override
  String get becomeCoachBody => 'درّب عملاء بالطريقة اللي تناسبك. اعمل الخطط، حدد سعرك، وسيب الباقي على التطبيق.';

  @override
  String get registerAsCoach => 'سجّل كمدرب';

  @override
  String get coachRegistration => 'تسجيل مدرب';

  @override
  String get stepPersonal => 'بياناتك';

  @override
  String get stepProfessional => 'خبرتك';

  @override
  String get stepVerification => 'التحقق';

  @override
  String get fullName => 'الاسم بالكامل';

  @override
  String get phone => 'رقم الموبايل';

  @override
  String get specialities => 'التخصصات';

  @override
  String get yearsExperience => 'سنين الخبرة';

  @override
  String get certifications => 'الشهادات';

  @override
  String get bio => 'عنك';

  @override
  String get bioHint => 'بتدرّب إزاي ومين';

  @override
  String get verificationTitle => 'إيصال الدفع';

  @override
  String get verificationBody => 'ارفع صورة إيصال التحويل الخاص بالاشتراك. الأدمن بيراجعها قبل ما يتم قبول حسابك.';

  @override
  String get uploadDocument => 'ارفع صورة الإيصال';

  @override
  String get documentAttached => 'الإيصال مرفوع';

  @override
  String get submitApplication => 'ابعت للمراجعة';

  @override
  String get registrationSuccessful => 'تم التسجيل بنجاح';

  @override
  String get underReview => 'طلبك تحت المراجعة. تقدر تستخدم التطبيق دلوقتي، لكن مش هتقدر تستقبل عملاء غير بعد الموافقة.';

  @override
  String get goToDashboard => 'روح للوحة التحكم';

  @override
  String get pendingBadge => 'الطلب تحت المراجعة';

  @override
  String get skip => 'تخطي';

  @override
  String get alreadyHaveAccount => 'عندك حساب بالفعل؟';

  @override
  String get login => 'تسجيل الدخول';

  @override
  String get coachHeroLine1 => 'ابقَ';

  @override
  String get coachHeroLine2 => 'مدربًا';

  @override
  String get coachBenefit1Title => 'اعمل برامج مخصوصة';

  @override
  String get coachBenefit1Body => 'صمّم خطط تمرين لعملائك';

  @override
  String get coachBenefit2Title => 'دير عملاءك';

  @override
  String get coachBenefit2Body => 'تابع التقدم والأداء';

  @override
  String get coachBenefit3Title => 'كبّر مجتمعك';

  @override
  String get coachBenefit3Body => 'اوصل لناس أكتر وكبّر اسمك';

  @override
  String get personalInformation => 'المعلومات الشخصية';

  @override
  String get tellUsAboutYourself => 'احكيلنا عن نفسك';

  @override
  String get professionalInformation => 'المعلومات المهنية';

  @override
  String get tellUsWhatYouCoach => 'بتدرّب إيه؟';

  @override
  String get emailAddress => 'البريد الإلكتروني';

  @override
  String get dateOfBirth => 'تاريخ الميلاد';

  @override
  String get country => 'الدولة';

  @override
  String get chooseCountry => 'اختار دولتك';

  @override
  String get nextStep => 'الخطوة التالية';

  @override
  String get successLine1 => 'تم';

  @override
  String get successLine2 => 'التسجيل!';

  @override
  String get demoNothingSaved => 'وضع العرض: لم يتم حفظ أي شيء.';

  @override
  String get notSaved => 'لم يتم الحفظ';

  @override
  String get confirmAction => 'تأكيد';

  @override
  String get searchCountries => 'ابحث عن دولة';

  @override
  String get incompleteApplication => 'فيه بيانات مطلوبة ناقصة.';

  @override
  String get saveFailed => 'مقدرناش نحفظ الطلب.';

  @override
  String get uploadingDocument => 'بيترفع...';

  @override
  String get receiptReady => 'جاهز للإرسال مع الطلب';

  @override
  String get change => 'تغيير';
}
