// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'فت كلوب';

  @override
  String get navPlans => 'خططي';

  @override
  String get navProgress => 'التقدم';

  @override
  String get navChat => 'المحادثة';

  @override
  String get navClients => 'عملائي';

  @override
  String get navHome => 'الرئيسية';

  @override
  String get navPlan => 'خطتي';

  @override
  String get navExercises => 'التمارين';

  @override
  String get navProfile => 'الملف الشخصي';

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
  String get exercisesEmpty => 'مفيش تمرين مطابق للفلتر ده.';

  @override
  String get sessionLogEmpty =>
      'مفيش تمارين في التمرينة دي. المدرب لسه ما ضافهاش.';

  @override
  String get clientNameFallback => 'عميل من غير اسم';

  @override
  String get macroProtein => 'بروتين';

  @override
  String get macroCarb => 'كارب';

  @override
  String get macroFat => 'دهون';

  @override
  String get targetsWhyBody =>
      'السعرات = الوزن × (30 + 0.9 لكل يوم تمرين)، وبعدين الهدف بيحرّكها: التنشيف بينزّل 20%، اللياقة 10%، والتضخيم بيزوّد 10%. البروتين 2 جرام لكل كيلو في التنشيف و1.8 في غير كده، الدهون 25% من السعرات، والكارب الباقي.';

  @override
  String targetsWeightFallback(int kg) {
    return '$kg كجم (مفيش وزن مسجل، فحسبناها 75 كجم)';
  }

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
  String get foodSearchTitle => 'أضف من كتالوج الأكل';

  @override
  String get foodSearchHint => 'دوّر على أكل';

  @override
  String get foodSearchPrompt =>
      'اكتب حرفين على الأقل: البحث في كتالوج الأكل بتاع النادي.';

  @override
  String get foodSearchEmpty => 'مفيش في الكتالوج حاجة بالاسم ده.';

  @override
  String get foodSearchFailed => 'الكتالوج مردّش. جرّب تاني.';

  @override
  String get foodLogFailed => 'مش قادرين نحفظها في يومك. جرّب تاني.';

  @override
  String foodPer100(int kcal) {
    return '$kcal سعرة / 100 جم';
  }

  @override
  String foodMacros(int protein, int carbs, int fat) {
    return 'بروتين $protein · كارب $carbs · دهون $fat';
  }

  @override
  String get foodGrams => 'الوزن بالجرام';

  @override
  String get foodAddToDay => 'ضيفه ليومي';

  @override
  String get foodSearchRow => 'أضف من كتالوج الأكل';

  @override
  String get foodSearchRowBody => 'أكل حقيقي بسعراته وماكروزه';

  @override
  String get planMealsRow => 'وجبات مدربك';

  @override
  String get planMealsRowBody => 'امشي على الخطة اللي بعتهالك';

  @override
  String get membershipHeldTitle => 'اشتراكك الحالي';

  @override
  String get membershipRenewsOn => 'بيتجدد في';

  @override
  String get membershipCancel => 'إلغاء الاشتراك';

  @override
  String get membershipCancelTitle => 'تلغي الاشتراك؟';

  @override
  String get membershipCancelBody =>
      'الاشتراك بيتقفل دلوقتي مش آخر المدة اللي دفعتها: باقي وقتك مع المدرب ده بيروح، وهو مش هيشوفك كعميل عنده. لو رجعت تاني بتشترك من جديد بإيصال جديد. مفيش رجوع في الخطوة دي.';

  @override
  String get membershipCancelConfirm => 'الغيه';

  @override
  String get membershipCancelFailed =>
      'مش قادرين نلغي الاشتراك دلوقتي. جرّب تاني.';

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
  String get swapFood => 'بدّل';

  @override
  String get gramsUnit => 'جم';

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
  String get caloriesLabel => 'السعرات';

  @override
  String get caloriesHint => '0';

  @override
  String get fromCoachLibrary => 'من مكتبة مدربك';

  @override
  String get receiptSent => 'تم الإرسال';

  @override
  String get receiptDelivered => 'تم التسليم';

  @override
  String get receiptRead => 'تمت القراءة';

  @override
  String get receiptNotSent => 'لم يُرسل بعد';

  @override
  String get mealType => 'نوع الأكلة';

  @override
  String get retake => 'غيّر الصورة';

  @override
  String get notes => 'ملاحظات';

  @override
  String get notesHint => 'غدًا بعد التمرين - 550 كالوري';

  @override
  String mealCheckInChat(Object calories, Object note, Object slot) {
    return 'تسجيل وجبة · $slot\n$calories سعرة\n$note';
  }

  @override
  String get sendMealToCoach => 'ابعت الأكلة للمدرب';

  @override
  String get addPhotoPrompt => 'ضيف صورة للأكلة';

  @override
  String get changePhoto => 'غيّر الصورة';

  @override
  String get becomeCoachTitle => 'ابقَ مدرب';

  @override
  String get becomeCoachBody =>
      'اجذب عملاءك بالطريقة اللي تناسبك. اعمل الخطط، حدد سعرك، وسيب الباقي على التطبيق.';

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
  String get verificationBody =>
      'ارفع صورة إيصال التحويل الخاص بالاشتراك. الأدمن بيراجعها قبل ما يتم قبول حسابك.';

  @override
  String get uploadDocument => 'ارفع صورة الإيصال';

  @override
  String get documentAttached => 'الإيصال مرفوع';

  @override
  String get submitApplication => 'ابعت للمراجعة';

  @override
  String get registrationSuccessful => 'تم التسجيل بنجاح';

  @override
  String get underReview =>
      'طلبك تحت المراجعة. تقدر تستخدم التطبيق دلوقتي، لكن مش هتقدر تستقبل عملاء غير بعد الموافقة.';

  @override
  String get goToDashboard => 'روح للوحة التحكم';

  @override
  String get pendingBadge => 'الطلب تحت المراجعة';

  @override
  String get skip => 'تجاهل';

  @override
  String get alreadyHaveAccount => 'عندك حساب بالفعل؟';

  @override
  String get login => 'تسجيل الدخول';

  @override
  String get coachHeroLine1 => 'ابقى';

  @override
  String get coachHeroLine2 => 'مدرب';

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

  @override
  String get continueLabel => 'كمّل';

  @override
  String get orWord => 'أو';

  @override
  String get createYourAccount => 'اعمل حسابك';

  @override
  String get joinCommunity =>
      'خليك جزء من المجتمع الرياضي وابدأ تمرينك النهارده.';

  @override
  String get orContinueWith => 'أو كمّل بـ';

  @override
  String get checkoutPayByReceipt => 'الدفع بتحويل وإرسال الإيصال';

  @override
  String get checkoutTitle => 'الدفع';

  @override
  String get whatYouAreBuying => 'بتشتري إيه';

  @override
  String get paymentMethod => 'طريقة الدفع';

  @override
  String get cardNotConnected => 'الدفع بالكارت لسه مش متوصل';

  @override
  String get fromQuestionnaire => 'من الاستبيان';

  @override
  String get injuriesMedical => 'إصابات / حالة طبية';

  @override
  String get currentProgram => 'البرنامج الحالي';

  @override
  String get noProgramYet => 'مفيش برنامج متحدد لسه.';

  @override
  String get lastSession => 'آخر تمرينة';

  @override
  String get assignProgram => 'حدد برنامج';

  @override
  String get myClients => 'عملائي';

  @override
  String get thisWeek => 'التزام الأسبوع ده';

  @override
  String get years => 'سنين';

  @override
  String get clients => 'عميل';

  @override
  String get about => 'عنه';

  @override
  String get plans => 'الخطط';

  @override
  String get coachesTitle => 'المدربين';

  @override
  String get creditsTitle => 'الحقوق والتراخيص';

  @override
  String get exerciseData => 'بيانات التمارين';

  @override
  String get noThirdPartyData =>
      'مفيش بيانات تمارين من طرف تالت متضمنة لحد دلوقتي.';

  @override
  String get mediaTitle => 'الوسائط';

  @override
  String get openSource => 'مفتوح المصدر';

  @override
  String get openSourceBody =>
      'فلاتر والحزم اللي التطبيق مستخدمها، كل واحدة بترخيصها.';

  @override
  String get formCheckTitle => 'مراجعة الأداء';

  @override
  String get exerciseWord => 'التمرين';

  @override
  String get formCheckExerciseHint => 'بنش برس بالبار';

  @override
  String get welcomeBack => 'أهلاً بيك،';

  @override
  String get messageWord => 'رسالة';

  @override
  String get startWord => 'ابدأ';

  @override
  String get membershipsTitle => 'العضويات';

  @override
  String get chooseTier => 'اختار الباقة';

  @override
  String get currentMembership => 'العضوية الحالية';

  @override
  String get daysQuestion => 'هتتمرن كام يوم في الأسبوع؟';

  @override
  String get goalTitle => 'هدفك الرياضي';

  @override
  String get goalSubtitle => 'اختار الهدف اللي عايز توصله.';

  @override
  String get egWeight => 'مثال: 70';

  @override
  String get egHeight => 'مثال: 175';

  @override
  String get egAge => 'مثال: 25';

  @override
  String get injuriesTitle => 'عندك إصابة ولا وقت مفضل؟';

  @override
  String get injuriesSubtitle => 'قولنا لو عندك حاجة.';

  @override
  String get injuryLabel => 'عندك إصابة أو حالة طبية؟';

  @override
  String get preferredTime => 'وقت التمرين المفضل';

  @override
  String get optional => 'اختياري';

  @override
  String get pickYour => 'اختار';

  @override
  String get coachWord => 'المدرب';

  @override
  String get whereWorkout => 'بتتمرن فين؟';

  @override
  String get atGym => 'في الجيم';

  @override
  String get atHome => 'في البيت';

  @override
  String get yourPlanTitle => 'خطتي';

  @override
  String get nextUp => 'اللي بعده';

  @override
  String get targetsTitle => 'الأهداف';

  @override
  String get whySuggested => 'التطبيق اقترح كده ليه';

  @override
  String get currentTargetTitle => 'الهدف اللي هو عليه';

  @override
  String get pickExercises => 'اختار تمارين';

  @override
  String get searchCatalogue => 'ابحث في الكتالوج';

  @override
  String get nothingMatches => 'مفيش حاجة مطابقة للفلاتر دي.';

  @override
  String get targetMuscle => 'المستهدف';

  @override
  String get alsoWorked => 'بيشتغل كمان';

  @override
  String get assignToClient => 'حددها لعميل';

  @override
  String get demoProgramNotSaved => 'وضع تجريبي: البرنامج ما اتحفظش ولا اتبعت.';

  @override
  String get pushDayTitle => 'يوم البوش';

  @override
  String get startWorkout => 'ابدأ التمرينة';

  @override
  String get demoSessionNotSaved => 'وضع تجريبي: التمرينة ما اتحفظتش.';

  @override
  String get finishWorkout => 'خلّص التمرينة';

  @override
  String get kgUnit => 'كجم';

  @override
  String get weightHint => 'الوزن (كجم)';

  @override
  String get newWorkout => 'تمرينة جديدة';

  @override
  String get workoutNameHint => 'اسم التمرينة';

  @override
  String get noExercisesYet => 'مفيش تمارين لسه. ضيف أول واحد.';

  @override
  String get addExercises => 'ضيف تمارين';

  @override
  String get workoutPlanTitle => 'خطة التمرين';

  @override
  String get pushDayTwoLines => 'بوش\nيوم';

  @override
  String get focusWord => 'التركيز';

  @override
  String get focusChestShouldersTriceps => 'صدر، كتف\nتراي';

  @override
  String get viewPlan => 'شوف الخطة';

  @override
  String get caloriesBurned => 'السعرات المحروقة';

  @override
  String get kcalUnit => 'سعرة';

  @override
  String get assignToClientSheet => 'حددها لعميل';

  @override
  String get clientWord => 'العميل';

  @override
  String get startDate => 'تاريخ البداية';

  @override
  String get noteToClient => 'رسالة للعميل (اختياري)';

  @override
  String get noteToClientHint => 'أي حاجة لازم يعرفها قبل أول يوم';

  @override
  String get sendProgram => 'ابعت البرنامج';

  @override
  String get loadingMuscleMap => 'بيحمّل خريطة العضلات';

  @override
  String get pickWorkout => 'اختار تمرينة';

  @override
  String get restDay => 'يوم راحة';

  @override
  String withCoach(String name) {
    return 'مع $name';
  }

  @override
  String renewsOn(String date) {
    return 'بتتجدد $date';
  }

  @override
  String coachLine(String name) {
    return 'المدرب: $name';
  }

  @override
  String weekOfProgram(int week, Object total) {
    return 'أسبوع $week من $total';
  }

  @override
  String weekShort(int week, Object total) {
    return 'الأسبوع $week/$total';
  }

  @override
  String sentToCoach(String exercise) {
    return 'اتبعتت للمدرب: $exercise';
  }

  @override
  String kcalValue(String value) {
    return '$value كالوري';
  }

  @override
  String pickedCount(int count) {
    return '$count مختار';
  }

  @override
  String addToWorkout(int count) {
    return 'ضيف $count للتمرينة';
  }

  @override
  String get catalogueError => 'مقدرناش نحمّل الكتالوج.';

  @override
  String get workoutsError => 'مقدرناش نحمّل تمارينك.';

  @override
  String weekNumber(int n) {
    return 'أسبوع $n';
  }

  @override
  String get programSaveFailed => 'مقدرناش نحفظ البرنامج:';

  @override
  String setByCoach(String name) {
    return 'من المدرب $name';
  }

  @override
  String setsCount(int done, int total) {
    return '$done/$total مجموعة';
  }

  @override
  String get setSaveFailed => 'مقدرناش نحفظ المجموعة';

  @override
  String get saveThatFailed => 'مقدرناش نحفظ ده:';

  @override
  String setNumber(int number) {
    return 'مجموعة $number';
  }

  @override
  String exerciseCount(int count) {
    return '$count تمرين';
  }

  @override
  String get nextCaps => 'الخطوة التالية';

  @override
  String get confirmMembershipTitle => 'تأكيد العضوية';

  @override
  String get amountLabel => 'المبلغ';

  @override
  String get periodLabel => 'المدة';

  @override
  String get periodMonthly => 'كل شهر';

  @override
  String periodMonths(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n شهر',
      many: '$n شهر',
      few: '$n شهور',
      two: 'شهران',
      one: 'شهر',
    );
    return '$_temp0';
  }

  @override
  String get whatHappensNext => 'بيحصل إيه بعد كده';

  @override
  String get nextStepTransfer => 'حوّل المبلغ للمدرب واحتفظ بالإيصال.';

  @override
  String get nextStepUpload => 'ارفع صورة الإيصال هنا.';

  @override
  String get nextStepReview =>
      'الأدمن يراجعه. العضوية بتبقى فعّالة بعد الموافقة.';

  @override
  String get receiptSectionTitle => 'الإيصال';

  @override
  String get uploadReceiptLabel => 'ارفع صورة الإيصال';

  @override
  String get readingReceipt => 'بيقرأ الصورة...';

  @override
  String get receiptAttached => 'الإيصال مرفوع';

  @override
  String get receiptReadyToSend => 'جاهز للإرسال للمراجعة';

  @override
  String get changeReceipt => 'غيّر';

  @override
  String get sendForReview => 'ابعت للمراجعة';

  @override
  String get sendingRequest => 'بيتبعت...';

  @override
  String get receiptRequired => 'اختار صورة الإيصال الأول.';

  @override
  String get submitFailed => 'مقدرناش نبعت الطلب.';

  @override
  String get waitingTitle => 'مستني المراجعة';

  @override
  String get waitingBody =>
      'الإيصال وصل للأدمن. العضوية بتبقى فعّالة بعد الموافقة.';

  @override
  String get demoReceiptNote => 'تجريبي: مفيش حاجة اترفعت ولا اتحفظت.';

  @override
  String get pendingMembership => 'تحت المراجعة';

  @override
  String get pendingBody => 'مستني الأدمن يراجع الإيصال.';

  @override
  String choosePlan(String name) {
    return 'اختار $name';
  }

  @override
  String get yourCurrentTier => 'الباقة الحالية';

  @override
  String noTiersCoach(String name) {
    return '$name لسه ما نزّلش باقة.';
  }

  @override
  String get noTiersYet =>
      'مفيش باقات لسه. العضويات بتيجي من المدرب، فدي هتظهر لما يبقى عندك مدرب.';

  @override
  String get perMonthShort => 'شهر';

  @override
  String get perMonthLong => 'شهر';

  @override
  String perMonthsShort(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n شهر',
      many: '$n شهر',
      few: '$n شهور',
      two: 'شهران',
      one: 'شهر',
    );
    return '$_temp0';
  }

  @override
  String perMonths(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n شهر',
      many: '$n شهر',
      few: '$n شهور',
      two: 'شهران',
      one: 'شهر',
    );
    return '$_temp0';
  }

  @override
  String get savingWorkout => 'بيتحفظ...';

  @override
  String get saveWorkout => 'احفظ التمرينة';

  @override
  String get setupNeededTitle => 'الإعداد لسه ما خلصش';

  @override
  String get setupNeededBody =>
      'التطبيق محتاج ترحيلات قاعدة البيانات تتنفّذ على السيرفر قبل ما الشاشة دي توري بيانات حقيقية. شغّلها، وبعدها افتح التطبيق تاني.';

  @override
  String get setupNeededSchema => 'قاعدة البيانات ناقصة الترحيلات';

  @override
  String get photoFailed => 'الصورة ما اترفعتش. جرّب تاني.';

  @override
  String get profileNoName => 'ملفك الشخصي';

  @override
  String get savingPhoto => 'بيترفع';

  @override
  String get photoNeedsConnection =>
      'لازم التطبيق يتوصل بالسيرفر عشان تضيف صورة.';

  @override
  String get profileRoleCoach => 'مدرب';

  @override
  String get profileRoleClient => 'عميل';

  @override
  String get accountDetails => 'بيانات الحساب';

  @override
  String get profileName => 'الاسم';

  @override
  String get profilePhone => 'الموبايل';

  @override
  String get coachingDetails => 'بيانات التدريب';

  @override
  String get profileYears => 'الخبرة';

  @override
  String profileYearsValue(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n سنة',
      many: '$n سنة',
      few: '$n سنوات',
      two: 'سنتين',
      one: 'سنة',
    );
    return '$_temp0';
  }

  @override
  String get profileSpecialities => 'التخصصات';

  @override
  String get profilePlanPrice => 'سعر الخطة';

  @override
  String get profileVerification => 'الهوية';

  @override
  String get profileOnFile => 'مرفوعة';

  @override
  String get profileYourCoach => 'مدربك';

  @override
  String get profileYourPlan => 'خطتك';

  @override
  String get profileNoCoach => 'لسه مفيش مدرب';

  @override
  String get profileNoPlan => 'لسه مفيش خطة';

  @override
  String get profilePreferences => 'التفضيلات';

  @override
  String get profileMore => 'المزيد';

  @override
  String get loadErrorTitle => 'مش قادرين نوصل للسيرفر';

  @override
  String get loadErrorBody => 'اتأكد من النت وجرّب تاني. مفيش حاجة ضاعت.';

  @override
  String get specialtyStrength => 'قوة';

  @override
  String get specialtyCardio => 'كارديو';

  @override
  String get specialtyYoga => 'يوجا';

  @override
  String get specialtyBoxing => 'ملاكمة';

  @override
  String get specialtyNutrition => 'تغذية';

  @override
  String get specialtyRehab => 'تأهيل';

  @override
  String get loadSlowTitle => 'السيرفر بياخد وقت على ما يرد';

  @override
  String get loadSlowBody =>
      'الطلب اتأخر أكتر من المتوقع. جرّب تاني بعد لحظة. مفيش حاجة ضاعت.';

  @override
  String get loadServerTitle => 'حصلت مشكلة عندنا';

  @override
  String get loadServerBody =>
      'السيرفر رد بخطأ. جرّب تاني بعد شوية. مفيش حاجة ضاعت.';

  @override
  String get retry => 'جرّب تاني';

  @override
  String get notificationsEmptyTitle => 'لسه مفيش إشعارات';

  @override
  String get chatEmptyTitle => 'لسه مفيش رسائل';

  @override
  String planCoachLine(String name) {
    return 'المدرب: $name';
  }

  @override
  String get profileTitle => 'حسابي';

  @override
  String get signOut => 'تسجيل الخروج';

  @override
  String get languageStoredOnDevice =>
      'محفوظة على الجهاز ده. بتفضل زي ما هي بعد ما تقفل التطبيق.';

  @override
  String get enterYourName => 'اكتب اسمك.';

  @override
  String get enterValidEmail => 'اكتب بريد إلكتروني صحيح.';

  @override
  String get passwordTooShort => 'كلمة السر لازم 8 حروف على الأقل.';

  @override
  String get passwordsDoNotMatch => 'كلمتين السر مش زي بعض.';

  @override
  String get confirmYourEmail => 'افتح بريدك وأكد العنوان، وبعدها سجّل الدخول.';

  @override
  String get emailAlreadyUsed =>
      'البريد ده عليه حساب بالفعل. سجّل الدخول بدل كده.';

  @override
  String get passwordRejected => 'السيرفر رفض كلمة السر دي. جرّب واحدة أقوى.';

  @override
  String get signUpFailed => 'مقدرناش نعمل الحساب.';

  @override
  String get signUpNoBackend =>
      'النسخة دي مش متوصلة بالسيرفر، فمفيش حساب اتكون. جرّب نسخة متوصلة.';

  @override
  String get signUpRateLimited =>
      'بعتنالك رسايل تأكيد كتير في وقت قصير. استنى ساعة وجرّب تاني.';

  @override
  String get signUpEmailRejected => 'السيرفر رفض البريد ده. جرّب بريد تاني.';

  @override
  String get signUpNoConnection =>
      'مش قادرين نوصل بالسيرفر. اتأكد من النت وجرّب تاني.';

  @override
  String get changeTheEmail => 'غيّر الإيميل';

  @override
  String get accountCreatedAnswersPending =>
      'الحساب اتعمل، بس الإجابات ماحصلتش. دوس تاني تكمل.';

  @override
  String get noReviewsYet => 'مفيش تقييمات لسه';

  @override
  String get creatingAccount => 'بيتعمل...';

  @override
  String get nextWord => 'التالي';

  @override
  String get passwordWord => 'كلمة السر';

  @override
  String get confirmPassword => 'تأكيد كلمة السر';

  @override
  String get fullNameLabel => 'الاسم بالكامل';

  @override
  String get tabNotBuiltYet => 'الجزء ده لسه ما اتبناش.';

  @override
  String get enterWeight => 'اكتب وزنك بالكيلو.';

  @override
  String get enterHeight => 'اكتب طولك بالسنتيمتر.';

  @override
  String get enterAge => 'اكتب سنك.';

  @override
  String get weightKgLabel => 'الوزن (كجم)';

  @override
  String get heightCmLabel => 'الطول (سم)';

  @override
  String get ageLabel => 'السن';

  @override
  String get chooseDays => 'اختار عدد الأيام.';

  @override
  String get days12 => '1-2\nيوم';

  @override
  String get days34 => '3-4\nيوم';

  @override
  String get days56 => '5-6\nيوم';

  @override
  String get days7 => '7\nيوم';

  @override
  String get finishWord => 'خلّص';

  @override
  String get progressTitle => 'التقدّم';

  @override
  String get progressFailed => 'مقدرناش نقرا سجلك.';

  @override
  String get progressSessions => 'تمرينات';

  @override
  String get progressSets => 'مجموعات';

  @override
  String exercisesCountLabel(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'تمرين',
      many: 'تمرين',
      few: 'تمارين',
      two: 'تمرينين',
      one: 'تمرين',
    );
    return '$_temp0';
  }

  @override
  String setsCountLabel(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'مجموعة',
      many: 'مجموعة',
      few: 'مجموعات',
      two: 'مجموعتين',
      one: 'مجموعة',
    );
    return '$_temp0';
  }

  @override
  String get progressVolume => 'الحجم';

  @override
  String get progressThisWeek => 'الأسبوع ده';

  @override
  String get progressRecent => 'آخر التمرينات';

  @override
  String get progressEmpty =>
      'مفيش حاجة متسجلة لسه. المجموعات هتظهر هنا أول ما تخلّص واحدة.';

  @override
  String get weekdaySun => 'حد';

  @override
  String get weekdayMon => 'اتنين';

  @override
  String get weekdayTue => 'تلات';

  @override
  String get weekdayWed => 'أربع';

  @override
  String get weekdayThu => 'خميس';

  @override
  String get weekdayFri => 'جمعة';

  @override
  String get weekdaySat => 'سبت';

  @override
  String get chatTitle => 'الشات';

  @override
  String get chatEmpty => 'مفيش رسائل لسه. سلّم على مدربك.';

  @override
  String get chatHint => 'اكتب رسالة';

  @override
  String get chatSend => 'ابعت';

  @override
  String get chatFailed => 'مقدرناش نبعت.';

  @override
  String get chatLoadFailed => 'مقدرناش نقرا المحادثة.';

  @override
  String setsOnly(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مجموعة',
      many: '$count مجموعة',
      few: '$count مجموعات',
      two: 'مجموعتين',
      one: 'مجموعة',
    );
    return '$_temp0';
  }

  @override
  String get chatNotLive => 'مش مباشر. بيقرا لما تفتح الشاشة.';

  @override
  String get chatYou => 'أنت';

  @override
  String chatLastMessage(String time) {
    return 'آخر رسالة $time';
  }

  @override
  String chatLoadedAt(String time) {
    return 'آخر قراءة الساعة $time';
  }

  @override
  String get chatTyping => 'بيكتب...';

  @override
  String chatQueued(int count) {
    return '$count لم تُرسل بعد';
  }

  @override
  String get chatAttachPhoto => 'إرفاق صورة';

  @override
  String get attachPhoto => 'صورة';

  @override
  String get attachVideo => 'فيديو';

  @override
  String get chatAttachmentFailed => 'الصورة لم تُرسل.';

  @override
  String get chatImageUnavailable => 'الصورة مش ظاهرة';

  @override
  String get chatPlayVideo => 'شغّل الفيديو';

  @override
  String get chatVideoUnavailable => 'الفيديو مش ظاهر';

  @override
  String get catalogueReadFailed => 'مقدرناش نقرا الكاتالوج.';

  @override
  String get catalogueLoading => 'بيقرا الكاتالوج...';

  @override
  String get injuryLabelShort => 'إصابة أو حالة طبية';

  @override
  String get demoCoachHeadline => 'مدرب قوة';

  @override
  String demoClientsCount(String count) {
    return '$count ألف عميل';
  }

  @override
  String get planMonthly => 'شهري';

  @override
  String get planThreeMonths => '3 شهور';

  @override
  String demoSubscribePrice(String price) {
    return 'اشترك بـ $price في الشهر';
  }

  @override
  String get bpBack => 'الظهر';

  @override
  String get bpChest => 'الصدر';

  @override
  String get bpUpperLegs => 'الفخذ';

  @override
  String get bpLowerLegs => 'الساق';

  @override
  String get bpWaist => 'الوسط';

  @override
  String get bpArms => 'الدراع';

  @override
  String get bpShoulders => 'الكتف';

  @override
  String get bpCore => 'البطن';

  @override
  String get bpFullBody => 'الجسم كله';

  @override
  String get bpNeck => 'الرقبة';

  @override
  String get eqBarbell => 'بار';

  @override
  String get eqDumbbell => 'دمبل';

  @override
  String get eqBodyWeight => 'وزن الجسم';

  @override
  String get eqLeverageMachine => 'جهاز برافعة';

  @override
  String get eqSledMachine => 'جهاز سلي';

  @override
  String get eqCable => 'كابل';

  @override
  String get eqMachine => 'جهاز';

  @override
  String get eqBands => 'أستيك';

  @override
  String get eqKettlebell => 'كيتل بل';

  @override
  String get eqSmithMachine => 'جهاز سميث';

  @override
  String get eqStabilityBall => 'كورة توازن';

  @override
  String get eqEzBarbell => 'بار متعرج';

  @override
  String get accountTypeTrain => 'عايز\nأتمرن';

  @override
  String get accountTypeCoach => 'أنا\nمدرب';

  @override
  String get welcomeBackTitle => 'أهلاً بيك تاني';

  @override
  String get signInSubtitle => 'ادخل على حسابك وكمّل من حيث ما وقفت.';

  @override
  String get signingIn => 'بيسجّل الدخول...';

  @override
  String get enterPassword => 'اكتب كلمة السر.';

  @override
  String get signInFailed => 'مقدرناش نسجّل الدخول.';

  @override
  String get registerAsClient => 'اعمل حساب';

  @override
  String get goToSignIn => 'عندي حساب بالفعل';

  @override
  String get registerTab => 'حساب جديد';

  @override
  String get signInTab => 'تسجيل الدخول';

  @override
  String get slideOneTitleAccent => 'كوتشك';

  @override
  String get demoCoach1Name => 'أحمد خالد';

  @override
  String get demoCoach2Name => 'عمر حسن';

  @override
  String get demoCoach3Name => 'كريم عادل';

  @override
  String get roleStrength => 'مدرب قوة';

  @override
  String get roleFatLoss => 'أخصائي خسارة دهون';

  @override
  String get roleCalisthenics => 'مدرب كاليسثينكس';

  @override
  String get filterAll => 'الكل';

  @override
  String get filterStrength => 'قوة';

  @override
  String get filterFatLoss => 'خسارة دهون';

  @override
  String get filterCalisthenics => 'كاليسثينكس';

  @override
  String get view => 'اعرض';

  @override
  String get subscribedBadge => 'مشترك';

  @override
  String get coachFallbackName => 'مدرب';

  @override
  String get statYearsUnit => 'سنة';

  @override
  String get plansEmpty =>
      'المدرب لم ينشر باقات للاشتراك بعد. كلّمه، أو اختر مدربًا آخر.';

  @override
  String get plansFailed =>
      'تعذر تحميل الباقات. تحقق من الاتصال وحاول مرة أخرى.';

  @override
  String get membershipsBannerTitle => 'عضويتك مع مدربك';

  @override
  String get membershipsBannerBody =>
      'المدرب هو من يحدد الباقات والأسعار، والإيصال يُراجع قبل التفعيل.';

  @override
  String get nextPaymentLabel => 'الدفعة القادمة';

  @override
  String get statusLabel => 'الحالة';

  @override
  String get manageMembership => 'إدارة العضوية';

  @override
  String get talkToCoach => 'كلّم مدربك';

  @override
  String get statYearsCaption => 'سنوات';

  @override
  String get statSessionsWeekCaption => 'حصة/أسبوع';

  @override
  String get statClientsUnit => 'عميل';

  @override
  String get bestValue => 'أفضل قيمة';

  @override
  String get demoCoachBio =>
      'بناء العضل وحرق الدهون والوصول لهدفك بخطة مخصصة ومتابعة من مدرب محترف.';

  @override
  String pricePerMonth(String price) {
    return '$price / شهر';
  }

  @override
  String get onboardingTitleTwoA => 'اركض نحو';

  @override
  String get onboardingTitleTwoB => 'نسخة أصح';

  @override
  String get onboardingTitleTwoC => 'منك';

  @override
  String get onboardingTitleThreeA => 'كل تكرار';

  @override
  String get onboardingTitleThreeB => 'محسوب';

  @override
  String get onboardingTitleOne => 'اختار';

  @override
  String get onboardingBodyOne => 'مدربين حقيقيين وخطط مخصوصة،\nوتقدّم تشوفه';

  @override
  String get onboardingBodyTwo => 'كل جولة وكل تكرار متسجلين أول بأول.';

  @override
  String get onboardingBodyThree => 'صور وفيديوهات وأرقام،\nفي مكان واحد';

  @override
  String get onboardingFinish => 'يلا نبدأ';

  @override
  String get formCheckRecord => 'صوّر دلوقتي';

  @override
  String get formCheckPickClip => 'اختار فيديو';

  @override
  String get formCheckChangeClip => 'غيّر الفيديو';

  @override
  String get formCheckSend => 'ابعت للمدرب';

  @override
  String get formCheckSending => 'بيتبعت...';

  @override
  String get formCheckRetry => 'حاول تاني';

  @override
  String get formCheckNoteLabel => 'ملاحظة للمدرب (اختياري)';

  @override
  String get formCheckNoteHint => 'يبص على إيه؟';

  @override
  String get formCheckHelper =>
      'صوّر المجموعة أو اختار فيديو صوّرته قبل كده. المدرب يراجع الأداء ويرد عليك في الشات.';

  @override
  String get formCheckReady => 'جاهز للإرسال';

  @override
  String get formCheckUploadSlow =>
      'الفيديو خد وقت طويل في الرفع. جرب تاني على شبكة أحسن، أو ابعت فيديو أقصر.';

  @override
  String get formCheckPreviewFailed =>
      'الفيديو ده مش بيتشغل على الموبايل. تقدر تبعته للكوتش برضه.';

  @override
  String get formCheckTooBig =>
      'الفيديو أكبر من ١٠ ميجا. صوّره من التطبيق، أو اختار فيديو أقصر.';

  @override
  String get formCheckCameraDenied =>
      'اسمح للتطبيق بالكاميرا من إعدادات الموبايل وحاول تاني.';

  @override
  String get formCheckMissingBucket =>
      'مخزن الفيديوهات لسه مش متظبط على المشروع. اطلب من النادي يكمّل الإعداد وحاول تاني.';

  @override
  String get formCheckNoCoach =>
      'لسه مفيش مدرب مربوط بحسابك، فمفيش حد تبعتهوله.';

  @override
  String get formCheckDemo => 'وضع العرض: مفيش حاجة اتبعتت.';

  @override
  String get formCheckFailed => 'مش اتبعت:';

  @override
  String get formCheckClipsTitle => 'فيديوهات مراجعة الأداء';

  @override
  String get formCheckNoClips => 'لسه مبعتش أي فيديو.';

  @override
  String get formCheckNoBackend =>
      'الفيديوهات تظهر هنا لما التطبيق يتوصل بالسيرفر.';

  @override
  String get formCheckFileGone => 'الملف مش موجود في التخزين.';

  @override
  String get formCheckWatched => 'اتشاف';

  @override
  String get formCheckUnwatched => 'لسه مااتشافش';

  @override
  String get closeWord => 'إغلاق';

  @override
  String get accountTypeTitle => 'اختار نوع الحساب';

  @override
  String get accountTypeHint => 'تقدر تغيّره بعدين من البروفايل.';

  @override
  String get notifAnnouncementTitle => 'رسالة من فريق التطبيق';

  @override
  String get notifApplicationApprovedTitle => 'طلب الانضمام كمدرب اتقبل';

  @override
  String get notifApplicationApprovedBody =>
      'بقيت مدرب. عملاؤك هيظهروا في قايمتك.';

  @override
  String get notifApplicationRejectedTitle => 'طلب الانضمام كمدرب اترفض';

  @override
  String get notifApplicationRejectedBody =>
      'تقدر تقدّم تاني بالمستندات المطلوبة.';

  @override
  String get notifSubscriptionApprovedTitle => 'اشتراكك اتفعّل';

  @override
  String get notifSubscriptionApprovedBody => 'خطتك بقت على حسابك.';

  @override
  String get notifSubscriptionRejectedTitle => 'إيصال الدفع اترفض';

  @override
  String get notifSubscriptionRejectedBody =>
      'ابعت صورة واضحة للإيصال وحاول تاني.';

  @override
  String get notificationsTitle => 'الإشعارات';

  @override
  String get notificationsEmpty =>
      'لسه مفيش حاجة. قرارات طلبك واشتراكك تظهر هنا.';

  @override
  String get notificationsMarkAllRead => 'علّم الكل كمقروء';

  @override
  String get notificationsUnread => 'غير مقروء';

  @override
  String get notificationsNoBackend =>
      'الإشعارات تظهر هنا لما التطبيق يتوصل بالسيرفر.';

  @override
  String get newHere => 'جديد هنا؟';

  @override
  String get todayWord => 'النهارده';

  @override
  String get yesterdayWord => 'امبارح';

  @override
  String get month1 => 'يناير';

  @override
  String get month2 => 'فبراير';

  @override
  String get month3 => 'مارس';

  @override
  String get month4 => 'أبريل';

  @override
  String get month5 => 'مايو';

  @override
  String get month6 => 'يونيو';

  @override
  String get month7 => 'يوليو';

  @override
  String get month8 => 'أغسطس';

  @override
  String get month9 => 'سبتمبر';

  @override
  String get month10 => 'أكتوبر';

  @override
  String get month11 => 'نوفمبر';

  @override
  String get month12 => 'ديسمبر';

  @override
  String get homeTodayWorkout => 'تمرين اليوم';

  @override
  String get homeWeeklyProgress => 'تقدمك هذا الأسبوع';

  @override
  String get homeCaloriesBurned => 'السعرات المحروقة';

  @override
  String get homeStreak => 'أيام متتالية';

  @override
  String homeKcalValue(int kcal) {
    return '$kcal سعرة';
  }

  @override
  String homeDaysValue(int days) {
    return '$days يومًا';
  }

  @override
  String homeFactLine(int minutes, int exercises) {
    return '$minutes دقيقة · $exercises تمارين';
  }

  @override
  String get homeNoCoachYet => 'لسه مفيش مدرب';

  @override
  String get homeFindCoach => 'اختار مدرب عشان تبدأ خطة';

  @override
  String get homeNothingToday => 'مفيش حاجة النهاردة';

  @override
  String get homeSessionToCome => 'تفاصيل التمرين هتيجي';

  @override
  String get homeRestDay => 'يوم راحة';

  @override
  String get homeNotTracked => 'مش متسجل';

  @override
  String homeMinutesOnly(int minutes) {
    return '$minutes دقيقة';
  }

  @override
  String homeExercisesOnly(int exercises) {
    return '$exercises تمارين';
  }

  @override
  String get demoPushDay => 'يوم دفع';

  @override
  String get goalLoseWeight => 'خسارة الوزن';

  @override
  String get goalBuildMuscle => 'بناء عضل';

  @override
  String get goalGetFit => 'لياقة';

  @override
  String get goalStayHealthy => 'صحة أفضل';

  @override
  String get planBasicDescription => 'البرنامج والسجل، لوحدك.';

  @override
  String get planBasicFeatureOne => 'برنامج تدريبي من مدربك';

  @override
  String get planBasicFeatureTwo => 'مكتبة تمارين وسجلات';

  @override
  String get planProDescription => 'البرنامج مع مراجعة شهرية.';

  @override
  String get planProFeatureOne => 'كل حاجة في Basic';

  @override
  String get planProFeatureTwo => 'متابعة شهرية مع مدربك';

  @override
  String get planProFeatureThree => 'مراجعة صور الأكل';

  @override
  String get planEliteDescription => 'تواصل مباشر، وتعديل كل أسبوع.';

  @override
  String get planEliteFeatureOne => 'كل حاجة في Pro';

  @override
  String get planEliteFeatureTwo => 'تعديل خطة كل أسبوع';

  @override
  String get planEliteFeatureThree => 'شات مباشر مع مدربك';

  @override
  String get checkoutPrice => 'السعر';

  @override
  String get checkoutBilled => 'الدفع';

  @override
  String get checkoutPerMonth => '/ شهر';

  @override
  String checkoutPerMonths(int months) {
    return '/ $months شهور';
  }

  @override
  String get checkoutMonthly => 'شهري';

  @override
  String checkoutEveryMonths(int months) {
    return 'كل $months شهور';
  }

  @override
  String get checkoutSessions => 'الحصص';

  @override
  String checkoutSessionsAMonth(int count) {
    return '$count في الشهر';
  }

  @override
  String get checkoutParked =>
      'مفيش مزوّد دفع متوصل بالتطبيق دلوقتي. مفيش أي مبلغ بيتحسب ومفيش بيانات كارت بتتاخد هنا؛ الدفع المتاح هو تحويل وإرسال الإيصال لمدربك.';

  @override
  String get pickerBodyPart => 'عضو الجسم';

  @override
  String get pickerEquipment => 'الأدوات';

  @override
  String get muscleFront => 'أمامي';

  @override
  String get muscleBack => 'خلفي';

  @override
  String get musclePrimary => 'أساسي';

  @override
  String get muscleSecondary => 'ثانوي';

  @override
  String get targetsWeight => 'الوزن';

  @override
  String get targetsGoal => 'الهدف';

  @override
  String get targetsTrainingDays => 'أيام التمرين';

  @override
  String get targetsSuggestion => 'الاقتراح';

  @override
  String get targetsChanged => 'أرقامك (متعدلة)';

  @override
  String get targetsCalories => 'السعرات';

  @override
  String get targetsCarbs => 'الكارب (جم)';

  @override
  String get targetsFat => 'الدهون (جم)';

  @override
  String get targetsApprove => 'اعتمد الأرقام دي';

  @override
  String targetsDaysAWeek(int days) {
    return '$days في الأسبوع';
  }

  @override
  String targetsWeightKg(String kg) {
    return '$kg كجم';
  }

  @override
  String get demoPullDay => 'يوم سحب';

  @override
  String get demoLegsDay => 'أرجل';

  @override
  String get demoRestDay => 'يوم راحة';

  @override
  String get demoFullBody => 'جسم كامل';

  @override
  String get demoProgramTitle => 'محمود - برنامج 4 أسابيع';

  @override
  String get clientPlanEmpty =>
      'مدربك لسه مبعملش خطة. هتظهر هنا أول ما يبعتها.';

  @override
  String get creditsIntro =>
      'فيديوهات التمارين بيرفعها المدربين ومستضافة على التخزين بتاعنا. مفيش أي فيديو تابع لطرف تالت بيتعاد توزيعه في التطبيق.';

  @override
  String get creditsFlutter =>
      'فلاتر والحزم اللي التطبيق مستخدمها، كل واحدة بترخيصها.';

  @override
  String get sessionWord => 'تمرين';

  @override
  String get notAnswered => 'مش متجاوب';

  @override
  String get goalLoseWeightLower => 'خسارة الوزن';

  @override
  String get goalBuildMuscleLower => 'بناء عضل';

  @override
  String get goalGetInShape => 'شكل أحسن';

  @override
  String get goalGeneralFitness => 'لياقة عامة';

  @override
  String get clientDetailNoAnswers =>
      'لسه مفيش إجابات. هو مكمّلش الاستبيان، فمفيش حاجة هنا تبني عليها خطة.';

  @override
  String get clientDetailNothingReported => 'مفيش حاجة متبلغة.';

  @override
  String kcalOfTarget(int kcal) {
    return 'سعرة / $kcal';
  }

  @override
  String get todayWorkoutCaps => 'تمرين النهاردة';

  @override
  String setsByRepsText(int sets, String reps) {
    return '$sets جولات × $reps تكرار';
  }

  @override
  String setsByReps(int sets, int reps) {
    return '$sets جولات × $reps تكرار';
  }

  @override
  String get workoutSaveFailed => 'مش قادرين نحفظ التمرين دلوقتي. جرّب تاني.';

  @override
  String get goToLogin => 'روح لتسجيل الدخول';

  @override
  String get verifyEmailTitle => 'أكّد بريدك';

  @override
  String get verifyEmailBody =>
      'بعتنالك كود من ٦ أرقام على بريدك. اكتبه هنا لإكمال إنشاء الحساب.';

  @override
  String get codeWord => 'الكود المكوّن من ٦ أرقام';

  @override
  String get verifyAction => 'تأكيد';

  @override
  String get resendCode => 'ابعت كود جديد';

  @override
  String get codeSent => 'كود جديد في الطريق.';

  @override
  String get codeRejected => 'الكود غلط أو انتهت صلاحيته.';

  @override
  String get forgotPassword => 'نسيت كلمة السر؟';

  @override
  String get forgotTitle => 'استعادة كلمة السر';

  @override
  String get forgotBody => 'اكتب البريد المسجل عندنا وهنبعتلك كود من ٦ أرقام.';

  @override
  String get sendCode => 'ابعت الكود';

  @override
  String get resetTitle => 'اختر كلمة سر جديدة';

  @override
  String get newPasswordWord => 'كلمة السر الجديدة';

  @override
  String get resetAction => 'احفظها وادخل';

  @override
  String get resetDone => 'تم تحديث كلمة المرور. بنفتح حسابك الآن.';

  @override
  String get priceLabel => 'السعر';

  @override
  String get statusActiveLabel => 'نشطة';

  @override
  String get statusPendingLabel => 'بانتظار المراجعة';

  @override
  String get statusExpiredLabel => 'منتهية';

  @override
  String get manageSheetBody =>
      'تغيير الباقة يتم مع مدربك. أرسل له رسالة وسيراجع طلبك.';

  @override
  String get workoutPlanLabel => 'خطة التمرين';

  @override
  String get todaysWorkout => 'تمرين اليوم';

  @override
  String setsReps(int sets, String reps) {
    return '$sets × $reps';
  }

  @override
  String get restDayBody =>
      'لا يوجد تمرين مجدول اليوم. مدربك سيجدول جلستك القادمة.';

  @override
  String get sessionEmptyBody => 'لم يضف مدربك تمارين لهذه الجلسة بعد.';

  @override
  String get openWorkout => 'افتح الجلسة';

  @override
  String get homeFailed => 'مش قادرين نجيب بياناتك دلوقتي.';

  @override
  String get availableLabel => 'المتاحة';

  @override
  String get thisWeekLabel => 'هذا الأسبوع';

  @override
  String get nextSessionsLabel => 'حصصك القادمة';

  @override
  String get nothingScheduled => 'مدربك لم يجدول شيئًا هذا الأسبوع بعد.';

  @override
  String get scheduledState => 'مجدولة';

  @override
  String get doneState => 'خلصت';

  @override
  String get focusLabel => 'التركيز';

  @override
  String setsRepsFull(int sets, String reps) {
    return '$sets مجموعة × $reps تكرار';
  }

  @override
  String get workoutFailed => 'مش قادرين نجيب التمرين ده دلوقتي.';

  @override
  String get programmeLabel => 'البرنامج';

  @override
  String get programmeFailed => 'تعذر تحميل برنامجك الآن.';

  @override
  String get programmeEmpty =>
      'لم يضع مدربك حصصًا في هذا الأسبوع من البرنامج بعد.';

  @override
  String restBetweenSets(int seconds) {
    return 'راحة $seconds ث';
  }

  @override
  String get allCoaches => 'كل المدربين';

  @override
  String get coachesSearchHint => 'ابحث عن مدرب';

  @override
  String get coachesEmpty => 'لا يوجد مدرب يطابق ذلك.';

  @override
  String get startSession => 'ابدأ التمرين';

  @override
  String get restLabel => 'راحة';

  @override
  String get skipRest => 'تجاهل الراحة';

  @override
  String get sessionSavedTitle => 'تم حفظ التمرين';

  @override
  String get sessionSavedBody => 'كل مجموعة سجلتها أصبحت في تقدمك.';

  @override
  String get sessionStartFailed => 'تعذر بدء هذه الحصة الآن.';

  @override
  String get sessionFinishFailed =>
      'تعذر حفظ الحصة. مجموعاتك محفوظة؛ حاول مرة أخرى.';

  @override
  String get doneWord => 'تم';

  @override
  String get navAllScreens => 'كل الشاشات';

  @override
  String get navCredits => 'الحقوق والمصادر';

  @override
  String get navContinueToQuestionnaire => 'متابعة إلى الاستبيان';

  @override
  String get navFindACoach => 'اختر مدربًا';

  @override
  String get navProgramWeek => 'أسبوع البرنامج';

  @override
  String get navWorkoutDetail => 'تفاصيل التمرين';

  @override
  String get navWorkoutBrowse => 'مكتبة التمارين';

  @override
  String get navMuscleMap => 'خريطة العضلات';

  @override
  String get navWorkoutPlan => 'خطة التمرين';

  @override
  String get navSectionStart => 'البداية والحساب';

  @override
  String get navSectionCoaches => 'المدربون والعضويات';

  @override
  String get navSectionWorkouts => 'الرئيسية والتمارين';

  @override
  String get navSectionPlan => 'الخطة';

  @override
  String get navSectionYou => 'الوجبات والتقدم والملف';

  @override
  String get navSectionTools => 'أدوات المدرب';

  @override
  String get navSplash => 'شاشة البداية';

  @override
  String get navOnboarding => 'التعريف بالتطبيق';

  @override
  String get navAccountType => 'نوع الحساب';

  @override
  String get navSignIn => 'تسجيل الدخول';

  @override
  String get navRegister => 'إنشاء حساب';

  @override
  String get navResetPassword => 'استعادة كلمة المرور';

  @override
  String get navVerifyEmail => 'تأكيد البريد';

  @override
  String get navJourneyIntro => 'مقدمة الرحلة';

  @override
  String get navQuestionnaire => 'الاستبيان';

  @override
  String get navRegistrationSuccess => 'اكتمال التسجيل';

  @override
  String get navCoaches => 'المدربون';

  @override
  String get navCoachProfile => 'صفحة المدرب';

  @override
  String get navMembershipCheckout => 'إتمام الاشتراك';

  @override
  String get navCheckoutAlternate => 'الدفع (بديل)';

  @override
  String get navMemberships => 'العضويات';

  @override
  String get navWorkoutDetailScreen => 'تفاصيل التمرين';

  @override
  String get navActiveSession => 'الحصة الجارية';

  @override
  String get navSessionLog => 'سجل الحصة';

  @override
  String get navWorkoutBrowseScreen => 'مكتبة التمارين';

  @override
  String get navExerciseDetail => 'تفاصيل التمرين المفرد';

  @override
  String get navMuscleMapScreen => 'خريطة العضلات';

  @override
  String get navExercisePicker => 'اختيار التمارين';

  @override
  String get navPushDay => 'يوم الدفع';

  @override
  String get navWorkoutPlanScreen => 'خطة التمرين';

  @override
  String get navYourPlan => 'خطتك';

  @override
  String get navClientPlanScreen => 'خطة العميل';

  @override
  String get navProgramme => 'البرنامج';

  @override
  String get navProgramWeekScreen => 'أسبوع البرنامج';

  @override
  String get navMeals => 'الوجبات';

  @override
  String get navMealCheckIn => 'تسجيل وجبة';

  @override
  String get navFormCheck => 'تصحيح الأداء';

  @override
  String get navNotifications => 'الإشعارات';

  @override
  String get navCreditsScreen => 'الحقوق والمصادر';

  @override
  String get navTargets => 'الأهداف';

  @override
  String get navWorkoutBuilder => 'منشئ التمرين';

  @override
  String get membershipDetailTitle => 'العضويات';

  @override
  String get membershipChooseTier => 'اختار الباقة';

  @override
  String get membershipTransferReceipt => 'إيصال التحويل';

  @override
  String get membershipReceiptHint => 'صورة أو PDF للتحويل';

  @override
  String get membershipChooseFile => 'اختار';

  @override
  String get membershipUploaded => 'اترفع';

  @override
  String get membershipSendRequest => 'ابعت الطلب';

  @override
  String get membershipRequestSent => 'الطلب اتبعت';

  @override
  String get membershipRequestSentBody =>
      'الطلب اتبعت. النادي بيراجع التحويل ويبدأ الخطة.';

  @override
  String get navMembershipDetail => 'تفاصيل العضوية';

  @override
  String get plansSessionExpired =>
      'جلستك انتهت. سجّل الدخول تاني عشان تشوف الباقات.';

  @override
  String get statWeekSuffix => ' / أسبوع';

  @override
  String membershipReviews(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مراجعة',
      one: 'مراجعة واحدة',
    );
    return '$_temp0';
  }

  @override
  String get shareFailed => 'الصورة ما اتعملتش. جرّب تاني.';

  @override
  String get membershipSelected => 'مختارة';

  @override
  String get membershipViewDetails => 'شوف التفاصيل';

  @override
  String get membershipSelect => 'اختار';

  @override
  String get membershipContinue => 'كمّل بالعضوية';

  @override
  String get chatRefusedTitle => 'الشات مش متاح لسه';

  @override
  String get workoutGone => 'التمرين ده مش متاح دلوقتي';

  @override
  String get profileUpdate => 'تحديث';

  @override
  String get profileSaving => 'جاري الحفظ...';

  @override
  String get profileSaved => 'اتحفظ.';

  @override
  String get profileSaveFailed => 'مقدرناش نحفظ. جرّب تاني.';

  @override
  String get profileSaveNetwork => 'مش قادرين نوصل للسيرفر. مفيش حاجة اتحفظت.';

  @override
  String get profileSaveInvalid => 'اتأكد من الاسم والرقم وجرّب تاني.';

  @override
  String get profileNameRequired => 'الاسم ما ينفعش يبقى فاضي.';

  @override
  String get profilePhoneInvalid => 'اكتب رقم موبايل صح، أو سيب الخانة فاضية.';

  @override
  String get homeNutritionTitle => 'خطة الأكل';

  @override
  String get homeNutritionKcal => 'سعرة النهاردة';

  @override
  String get mineTag => 'تمرينتي';

  @override
  String get noCoachPlanTitle => 'معندكش خطة من المدرب';

  @override
  String get noCoachPlanBody =>
      'اعمل خطتك بنفسك: اختار التمارين، حدد المجموعات والتكرارات والوزن، واحفظها وابدأ التمرين.';

  @override
  String get buildOwnPlan => 'اعمل خطة بنفسك';

  @override
  String get setsWord => 'مجموعات';

  @override
  String get repsWord => 'تكرارات';

  @override
  String get setColumnWord => 'المجموعة';

  @override
  String get previousColumnWord => 'السابق';

  @override
  String get rangeColumnWord => 'مدى';

  @override
  String get kgColumnWord => 'كغ';

  @override
  String get addSet => 'إضافة مجموعة';

  @override
  String get addExercise => 'إضافة تمرينة';

  @override
  String get ownPlanNameHint => 'سمّي خطتك';

  @override
  String get ownPlanEmptyBody => 'ضيف أول تمرين من الكتالوج.';

  @override
  String get saveWord => 'حفظ';

  @override
  String get savePlan => 'احفظ الخطة';

  @override
  String get waterTitle => 'الماء';

  @override
  String get waterCups => 'كوب مياه';

  @override
  String get waterGoalReached => 'وصلت لهدفك';

  @override
  String get waterSaveFailed =>
      'مش قادر أحفظ كبايات الماية. اتأكد من النت وجرب تاني.';

  @override
  String get allExercises => 'كل التمارين';

  @override
  String get seeAll => 'شوف الكل';

  @override
  String get bpUpperArms => 'ذراعين';

  @override
  String get bpLowerArms => 'ساعد';

  @override
  String get bpCardio => 'كارديو';

  @override
  String get exerciseLibrary => 'مكتبة التمارين';

  @override
  String get searchExercisesHint => 'ابحث عن تمارين...';

  @override
  String get filterFavourites => 'المفضلة';

  @override
  String get favouritesEmptyBody =>
      'لسه مفيش تمارين محفوظة. دوس على النجمة في أي تمرين يتحفظ هنا.';

  @override
  String get navLibrary => 'المكتبة';

  @override
  String get pushDayNoSession => 'مفيش تمرين النهارده';

  @override
  String get pushDayNoSessionBody =>
      'اليوم يوم راحة، أو مدربك لسه مجدولش تمرين. أول ما يجدول هيظهر هنا.';

  @override
  String get pushDayNoExercises => 'التمرين لسه فاضي';

  @override
  String get pushDayNoExercisesBody =>
      'المدرب عمل التمرين ولسه محطش فيه تمارين. مش بنعرض تمارين مش بتاعته.';

  @override
  String get targetsProtein => 'البروتين (جم)';

  @override
  String get targetsApproveNew => 'اعتمد نسخة جديدة';

  @override
  String get targetsApproving => 'بيتعتمد...';

  @override
  String targetsNotApproved(Object reason) {
    return 'ماعتمدش: $reason';
  }

  @override
  String targetsMacroLine(
      Object carb, Object fat, Object kcal, Object protein) {
    return '$kcal سعرة · بروتين $protein جم · كارب $carb جم · دهون $fat جم';
  }

  @override
  String get targetsCoachSets => 'مدربك هو اللي بيحدد الأرقام دي. بتقراها هنا.';

  @override
  String targetsSetBy(Object name) {
    return 'حددها $name';
  }

  @override
  String get targetsWaitingForCoach => 'مدربك لسه محددش الأرقام بتاعتك.';

  @override
  String get targetsNoCoach =>
      'مفيش مدرب ليك، فاقتراح التطبيق ليك وانت اللي بتعتمده.';

  @override
  String get daySunFull => 'الأحد';

  @override
  String get dayMonFull => 'الاتنين';

  @override
  String get dayTueFull => 'التلات';

  @override
  String get dayWedFull => 'الأربعاء';

  @override
  String get dayThuFull => 'الخميس';

  @override
  String get dayFriFull => 'الجمعة';

  @override
  String get daySatFull => 'السبت';

  @override
  String get profileTraining => 'التدريب';

  @override
  String get profileAccount => 'الحساب';

  @override
  String get profileTargets => 'الأهداف';

  @override
  String get profilePushDay => 'تمرين النهاردة';

  @override
  String get profileWorkoutPlan => 'خطة التمرين';

  @override
  String get profileMeals => 'الأكل';

  @override
  String get profileExerciseBrowse => 'التمارين بالمستهدف';

  @override
  String get profileCredits => 'مصادر الصور';

  @override
  String get profileMessageCoach => 'كلّم مدربك';

  @override
  String get profileMembership => 'الاشتراك';

  @override
  String get profileNotifications => 'الإشعارات';

  @override
  String get profileDanger => 'منطقة الخطر';

  @override
  String get profileSignOutBody => 'هتحتاج الباسورد بتاعك عشان تدخل تاني.';

  @override
  String get profileFormCheck => 'مراجعة الأداء';

  @override
  String get profileMyInfo => 'معلوماتي';

  @override
  String get profileMyInfoRow => 'بياناتي';

  @override
  String get profileSupport => 'الدعم والقانون';

  @override
  String get profileSupportFaq => 'الدعم والأسئلة';

  @override
  String get profileTerms => 'الشروط والأحكام';

  @override
  String get profilePrivacy => 'سياسة الخصوصية';

  @override
  String get profileLicenses => 'التراخيص القانونية';

  @override
  String get profileClearData => 'مسح جميع البيانات';

  @override
  String get profileClearDataBody => 'هذا الجهاز فقط';

  @override
  String get legalDraftBanner => 'مسودة - محتاجة مراجعة قبل النشر';

  @override
  String get termsTitle => 'الشروط والأحكام';

  @override
  String get termsBody =>
      'التطبيق بيوصلك بمدربك. المدرب هو اللي بيحدد التمرين والأرقام، والتطبيق بيوصّلها لك.\nالاشتراك بيتدفع للمدرب أو للجيم. التطبيق بيسجل حالة الاشتراك، مش بيحصّل الفلوس.\nالسعرات والماكروز اقتراح من التطبيق لحد ما مدربك يعتمدها.\nالتمرين مسؤوليتك: وقّف لو حسيت بألم، والتطبيق مش بديل عن الدكتور.\nأي استرجاع بيتفق عليه مع مدربك، والتطبيق مش بيتعامل فيه.';

  @override
  String get privacyTitle => 'سياسة الخصوصية';

  @override
  String get privacyBody =>
      'بنحفظ اللي انت بتديه: اسمك، موبايلك، إجابات الاستبيان، واللي بتسجله في التمرين والأكل.\nبياناتك على سيرفر التطبيق ومربوطة بحسابك، ومدربك بيشوف الجزء اللي يخص تمرينك.\nمش بنبيع بياناتك ومش بنشاركها مع حد تاني.\nالصور والفيديوهات اللي بتبعتها لمراجعة الأداء بيشوفها مدربك.\nتقدر تطلب من مدربك أو الدعم مسح حسابك.';

  @override
  String get supportTitle => 'الدعم والأسئلة';

  @override
  String get supportCoachRow => 'كلّم مدربك';

  @override
  String get faqRenewQ => 'الاشتراك بيتجدد إزاي؟';

  @override
  String get faqRenewA =>
      'بتجدد من صفحة العضويات. الدفع بيتم مع مدربك أو الجيم، والتطبيق بيسجل الحالة بس.';

  @override
  String get faqCreditQ => 'الكريدت إيه؟';

  @override
  String get faqCreditA => 'الكريدت هو جلسة عند مدربك، وبيظهر في صفحة اشتراكك.';

  @override
  String get faqLanguageQ => 'أغيّر اللغة منين؟';

  @override
  String get faqLanguageA =>
      'من بياناتي ← التفضيلات. الاختيار بيتخزن على الجهاز ده.';

  @override
  String get faqLibraryQ => 'فيه حاجة غلط في مكتبة التمارين';

  @override
  String get faqLibraryA =>
      'ابعت لمدربك رسالة فيها اسم التمرين والغلط اللي فيه.';

  @override
  String get clearDataTitle => 'مسح بيانات الجهاز';

  @override
  String get profileDeleteAccount => 'حذف الحساب';

  @override
  String get profileDeleteAccountBody => 'نهائي، ومفيش رجوع';

  @override
  String get deleteAccountTitle => 'حذف الحساب نهائيًا';

  @override
  String get deleteAccountBody =>
      'هيتحذف حسابك على السيرفر ومش هتقدر تدخل بيه تاني، وكل الأجهزة اللي داخلة عليه هتخرج في الحال. اسمك ورقمك وبياناتك هتختفي من عند مدربك ومن أي بحث. الإيميل والموبايل هيفضلوا مربوطين بالحساب المحذوف، فمش هينفع تعمل حساب جديد بنفس الإيميل. مفيش رجوع في الخطوة دي.';

  @override
  String get deleteAccountPassword => 'الباسورد';

  @override
  String get deleteAccountPasswordNeeded => 'اكتب الباسورد عشان نأكد إنه إنت.';

  @override
  String get deleteAccountConfirm => 'احذف الحساب';

  @override
  String get deleteAccountWrongPassword => 'الباسورد غلط. الحساب زي ما هو.';

  @override
  String get deleteAccountCoachClients =>
      'عندك عملاء على اشتراك شغّال. اطلب من الإدارة تنقلهم لكوتش تاني، وبعدها احذف حسابك.';

  @override
  String get deleteAccountAlready => 'الحساب ده محذوف بالفعل.';

  @override
  String get deleteAccountFailed =>
      'مش عارفين نحذف الحساب دلوقتي. جرّب تاني بعد شوية.';

  @override
  String get clearDataBody =>
      'هيتمسح من الجهاز ده: الجلسة (وهتخرج من الحساب)، اللغة اللي اخترتها، وأي بيانات متخزنة مؤقتًا. مفيش أي حاجة على السيرفر هتتمسح: تمارينك وأكلك وأهدافك واشتراكك هتفضل زي ما هي.';

  @override
  String get clearDataConfirm => 'امسح الجهاز ده';

  @override
  String get cancel => 'إلغاء';

  @override
  String get contentNotPublished => 'الصفحة دي لسه ماتنشرتش.';

  @override
  String get restMinus => '−15';

  @override
  String get restPlus => '+15';

  @override
  String get restPick => 'اختر وقت الراحة';

  @override
  String get restFinished => 'خلص وقت الراحة';

  @override
  String get chatSendingClip => 'المقطع بيتبعت…';

  @override
  String get chatDeleteTitle => 'حذف الرسالة';

  @override
  String get chatDeleteForMe => 'حذف عندي';

  @override
  String get chatDeleteForEveryone => 'حذف للطرفين';

  @override
  String get chatDeleted => 'اتحذفت الرسالة';

  @override
  String get chatCancel => 'إلغاء';

  @override
  String get addToSession => 'أضف إلى جلسة';

  @override
  String get weeklyScheduleTitle => 'جدول الأسبوع';

  @override
  String get chatRecordVoice => 'سجّل رسالة صوتية';

  @override
  String get chatMicDenied =>
      'الميكروفون مش مسموح. اسمح بيه من إعدادات الموبايل وجرب تاني.';

  @override
  String get chatVoiceFailed =>
      'الرسالة الصوتية مش اتبعتت. اتأكد من الاتصال وجرب تاني.';

  @override
  String get chatRecording => 'بيسجل…';

  @override
  String get chatRecordingFull => 'وصل للحد الأقصى، بيتبعت…';

  @override
  String get chatVoiceNote => 'رسالة صوتية';

  @override
  String get chatVoiceUnavailable => 'الرسالة دي مش بتشتغل.';

  @override
  String get pasteCode => 'الصق الكود';

  @override
  String get resetCodeTitle => 'أدخل الكود';

  @override
  String get resetCodeBody =>
      'أرسلنا كودًا من ٦ أرقام إلى بريدك. اكتبه هنا أو الصقه.';

  @override
  String get codeContinue => 'متابعة';

  @override
  String get passwordRule => '٨ أحرف على الأقل';

  @override
  String get passwordsDontMatch => 'كلمتا السر غير متطابقتين.';

  @override
  String get resetSavePassword => 'احفظ كلمة السر';

  @override
  String get resetChanged =>
      'تم تغيير كلمة السر. سجّل الدخول بكلمة السر الجديدة.';

  @override
  String get resetChangedTitle => 'تم تغيير كلمة السر';

  @override
  String get restFinishedTitle => 'خلص وقت الراحة';

  @override
  String get restFinishedBody => 'كمّل التمرينة.';

  @override
  String get mealCaloriesInvalid =>
      'اكتب السعرات بالأرقام، أو سيب الخانة فاضية.';

  @override
  String get clientPlansTitle => 'الاشتراكات';

  @override
  String get clientPlansHeading => 'اختار اشتراكك';

  @override
  String get clientPlansSubtitle =>
      'مفيش مدرب على حسابك، فاشتراكك مع النادي مباشرة. الأسعار اللي تحت هي اللي محدّدها الأدمن.';

  @override
  String get clientPlansEmpty => 'الأدمن لسه ما حطش خطط. جرّب تاني بعدين.';

  @override
  String get clientPlansSubscribe => 'اشترك في الخطة المختارة';

  @override
  String get clientPlansTrialEnded =>
      'التجربة المجانية خلصت. اختار خطة عشان تكمّل.';

  @override
  String get paymentSendTo => 'حوّل المبلغ على أي من دول';

  @override
  String get paymentSendToHint =>
      'بعد التحويل، ارفع صورة الإيصال تحت عشان يتأكد الاشتراك.';

  @override
  String get foodCatAll => 'الكل';

  @override
  String get foodCatChicken => 'دواجن';

  @override
  String get foodCatMeat => 'لحوم';

  @override
  String get foodCatFish => 'أسماك';

  @override
  String get foodCatEggs => 'بيض';

  @override
  String get foodCatDairy => 'ألبان';

  @override
  String get foodCatGrains => 'نشويات';

  @override
  String get foodCatVegetables => 'خضار';

  @override
  String get foodCatFruits => 'فواكه';

  @override
  String get foodCatNuts => 'مكسرات';

  @override
  String get foodCatLegumes => 'بقوليات';

  @override
  String get programsTitle => 'البرامج';

  @override
  String get programsExplore => 'استكشف';

  @override
  String get programsFilter => 'الفلتر';

  @override
  String get programsFilterClear => 'مسح الفلاتر';

  @override
  String programsFilterShow(Object count) {
    return 'عرض $count نتائج';
  }

  @override
  String get programsEmpty => 'مفيش برامج بالفلتر ده.';

  @override
  String get programsStart => 'اختار برنامج جاهز';

  @override
  String get programLevelBeginner => 'مبتدئ';

  @override
  String get programLevelIntermediate => 'متوسط';

  @override
  String get programLevelAdvanced => 'متقدم';

  @override
  String get programKitGym => 'صالة رياضية';

  @override
  String get programKitDumbbell => 'دمبل';

  @override
  String get programKitNone => 'بدون';

  @override
  String programRoutines(Object count) {
    return '$count روتينات';
  }

  @override
  String get programsLevel => 'المستوى';

  @override
  String get programsEquipment => 'المعدة';

  @override
  String get formCheckAnalyse => 'حلّل الحركة';

  @override
  String get formCheckAnalysing => 'بيحلّل الحركة...';

  @override
  String get formCheckAnalysisNeedsClip => 'اختار مقطع الأول.';

  @override
  String get formCheckAnalysisFailed => 'التحليل مشتغلش.';

  @override
  String get formCheckAnalysisTitle => 'تحليل الحركة';

  @override
  String get formCheckAnalysisOnPhone => 'اتعمل على الموبايل';

  @override
  String get formCheckMistakes => 'غلطات';

  @override
  String get formCheckGood => 'حلو';

  @override
  String get formCheckWhatToFix => 'إيه اللي تعمله';

  @override
  String get formCheckGeneralNotes => 'ملاحظات عامة على الحركة';

  @override
  String get formCheckNoReps => 'مفيش تكرار كامل اتعدّ في المقطع.';

  @override
  String get formCheckNoFindings => 'مفيش حاجة ظاهرة تستاهل التصحيح.';

  @override
  String get formCheckAnalysisCancel => 'وقف التحليل';
}
