import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'FIT CLUB — الكوتش';

  @override
  String get navHome => 'الرئيسية';

  @override
  String get navClients => 'العملاء';

  @override
  String get navMeals => 'مكتبة الأكل';

  @override
  String get navChat => 'الشات';

  @override
  String get navProfile => 'حسابي';

  @override
  String get signInTitle => 'دخول الكوتش';

  @override
  String get signInSubtitle => 'ادخل بحساب الكوتش.';

  @override
  String get emailLabel => 'الإيميل';

  @override
  String get passwordLabel => 'كلمة السر';

  @override
  String get signIn => 'دخول';

  @override
  String get signingIn => 'بيدخل…';

  @override
  String get signInFailed => 'الدخول فشل. راجع الإيميل وكلمة السر.';

  @override
  String get signOut => 'خروج';

  @override
  String get notCoachTitle => 'الحساب ده مش حساب كوتش';

  @override
  String get notCoachBody => 'تطبيق الكوتش بيفتح لحساب كوتش بس. ادخل بالحساب اللي بتدرّب بيه.';

  @override
  String get backToSignIn => 'رجوع للدخول';

  @override
  String get demoBadge => 'تجريبي';

  @override
  String get demoNote => 'مفيش باك إند متوصل: البيانات دي تجريبية ومفيش حاجة بتتحفظ.';

  @override
  String get loadErrorTitle => 'مقدرتش أحمّل';

  @override
  String get loadErrorBody => 'القراءة مجتش. جرّب تاني.';

  @override
  String get retry => 'جرّب تاني';

  @override
  String get commonCancel => 'إلغاء';

  @override
  String get commonSave => 'حفظ';

  @override
  String get commonDelete => 'امسح';

  @override
  String get commonAdd => 'ضيف';

  @override
  String get commonClose => 'اقفل';

  @override
  String get commonDone => 'تم';

  @override
  String get today => 'النهاردة';

  @override
  String get tomorrow => 'بكرة';

  @override
  String get yesterday => 'إمبارح';

  @override
  String get homeTitle => 'لوحتك';

  @override
  String homeGreeting(String name) {
    return 'أهلاً يا $name';
  }

  @override
  String get statClients => 'عميل نشط';

  @override
  String get statToday => 'جلسة النهاردة';

  @override
  String get statUnread => 'رسالة جديدة';

  @override
  String get statMeals => 'وجبة في المكتبة';

  @override
  String get todaySessions => 'جلسات النهاردة';

  @override
  String get todayEmpty => 'مفيش جلسات متسندة النهاردة.';

  @override
  String get quickActions => 'اختصارات';

  @override
  String get quickAssign => 'إسناد جلسة';

  @override
  String get quickProgram => 'برنامج جديد';

  @override
  String get quickMeal => 'وجبة جديدة';

  @override
  String get quickChat => 'افتح الشات';

  @override
  String get nextUp => 'الجاي';

  @override
  String get clientsTitle => 'العملاء';

  @override
  String get clientsSearch => 'دوّر على عميل';

  @override
  String get clientsEmpty => 'مفيش عميل عنده اشتراك شغّال. القائمة بتتملي لما حد يشترك معاك.';

  @override
  String get noSearchResults => 'مفيش نتايج بالكلمة دي.';

  @override
  String get sessionsThisWeek => 'جلسات الأسبوع';

  @override
  String weekOfProgram(int week, int weeks) {
    return 'أسبوع $week من $weeks';
  }

  @override
  String get noProgramYet => 'لسه مفيش برنامج';

  @override
  String get clientNoName => 'بدون اسم';

  @override
  String get clientDetailTitle => 'العميل';

  @override
  String get fromQuestionnaire => 'من الاستبيان';

  @override
  String get injuriesMedical => 'الإصابات والحالة الصحية';

  @override
  String get nothingReported => 'مفيش حاجة متسجلة.';

  @override
  String get currentProgram => 'البرنامج الحالي';

  @override
  String get upcomingSessions => 'الجلسات الجاية';

  @override
  String get noUpcoming => 'مفيش جلسات متسندة.';

  @override
  String get recentMeals => 'وجباته';

  @override
  String get noMealsYet => 'لسه مبعتش وجبات.';

  @override
  String get assignSession => 'إسناد جلسة';

  @override
  String get openChat => 'افتح الشات';

  @override
  String get noAnswersYet => 'لسه مملاش الاستبيان، فمفيش حاجة أبني عليها خطة.';

  @override
  String get answersDraft => 'لسه مخلصش الاستبيان.';

  @override
  String get goal => 'الهدف';

  @override
  String get level => 'المستوى';

  @override
  String get daysPerWeek => 'أيام الأسبوع';

  @override
  String get place => 'بيتمرن فين';

  @override
  String get weightKg => 'الوزن';

  @override
  String get heightCm => 'الطول';

  @override
  String get age => 'السن';

  @override
  String get preferredTime => 'الوقت المفضل';

  @override
  String get notAnswered => 'مش متسجل';

  @override
  String kgUnit(String value) {
    return '$value كجم';
  }

  @override
  String cmUnit(String value) {
    return '$value سم';
  }

  @override
  String get goalLoseWeight => 'تخسيس';

  @override
  String get goalBuildMuscle => 'تضخيم';

  @override
  String get goalGetInShape => 'لياقة';

  @override
  String get goalGeneralFitness => 'لياقة عامة';

  @override
  String get levelBeginner => 'مبتدئ';

  @override
  String get levelIntermediate => 'متوسط';

  @override
  String get levelAdvanced => 'متقدم';

  @override
  String get placeGym => 'الجيم';

  @override
  String get placeHome => 'البيت';

  @override
  String get timeMorning => 'الصبح';

  @override
  String get timeAfternoon => 'بعد الضهر';

  @override
  String get timeEvening => 'بالليل';

  @override
  String get planLabel => 'الباقة';

  @override
  String get phoneLabel => 'الموبايل';

  @override
  String joinedOn(String when) {
    return 'اشترك $when';
  }

  @override
  String lastTrained(String when) {
    return 'آخر جلسة $when';
  }

  @override
  String get programsTitle => 'البرامج';

  @override
  String get newProgram => 'برنامج جديد';

  @override
  String get programName => 'اسم البرنامج';

  @override
  String get weeksLabel => 'الأسابيع';

  @override
  String get notesLabel => 'ملاحظات';

  @override
  String get programDays => 'الأيام';

  @override
  String get weekWord => 'أسبوع';

  @override
  String weekLabel(int n) {
    return 'أسبوع $n';
  }

  @override
  String get restDay => 'راحة';

  @override
  String get pickSession => 'اختار جلسة';

  @override
  String get makeRest => 'خليها راحة';

  @override
  String get programSaved => 'البرنامج اتحفظ';

  @override
  String get saveFailed => 'الحفظ فشل';

  @override
  String get programsEmpty => 'لسه مفيش برامج. اعمل واحد وهيبان هنا.';

  @override
  String get deleteProgram => 'امسح البرنامج';

  @override
  String get confirmDeleteTitle => 'متأكد من المسح؟';

  @override
  String get confirmDeleteBody => 'هيتشال خلاص.';

  @override
  String assignedClients(int count) {
    return 'متسند لـ $count';
  }

  @override
  String programDaysCount(int count) {
    return '$count يوم تمرين';
  }

  @override
  String get programTitleRequired => 'اكتب اسم البرنامج الأول.';

  @override
  String get daysUnset => 'لسه مفيش أيام متحددة.';

  @override
  String get editProgram => 'عدّل البرنامج';

  @override
  String get sessionsTitle => 'الجلسات';

  @override
  String get newSession => 'جلسة جديدة';

  @override
  String get sessionName => 'اسم الجلسة';

  @override
  String get descriptionLabel => 'وصف';

  @override
  String get minutesLabel => 'دقايق';

  @override
  String get exercisesTitle => 'التمارين';

  @override
  String get addExercise => 'ضيف تمرين';

  @override
  String get exerciseName => 'اسم التمرين';

  @override
  String get setsLabel => 'سِتات';

  @override
  String get repsLabel => 'عدّات';

  @override
  String get restSeconds => 'راحة (ثانية)';

  @override
  String get noExercisesYet => 'لسه مفيش تمارين.';

  @override
  String get sessionSaved => 'الجلسة اتحفظت';

  @override
  String get sessionsEmpty => 'لسه مفيش جلسات. اعمل واحدة وهتبان هنا.';

  @override
  String exerciseCount(int count) {
    return '$count تمرين';
  }

  @override
  String setsCount(int count) {
    return '$count سِت';
  }

  @override
  String get deleteSession => 'امسح الجلسة';

  @override
  String get sessionTitleRequired => 'اكتب اسم الجلسة الأول.';

  @override
  String get exerciseRequired => 'ضيف تمرين واحد على الأقل.';

  @override
  String get editSession => 'عدّل الجلسة';

  @override
  String assignmentsThisWeek(int count) {
    return '$count هذا الأسبوع';
  }

  @override
  String get assignTitle => 'إسناد لعميل';

  @override
  String get pickClient => 'اختار العميل';

  @override
  String get pickDate => 'اختار التاريخ';

  @override
  String get assignDone => 'اتسندت للعميل';

  @override
  String get assignFailed => 'الإسناد فشل';

  @override
  String get noSessionsToAssign => 'اعمل جلسة الأول وبعدين اسندها.';

  @override
  String get noClientsToAssign => 'مفيش عملاء نشطين عندك لسه.';

  @override
  String get assign => 'إسناد';

  @override
  String get mealsTitle => 'مكتبة الوجبات';

  @override
  String get mealsSearch => 'دوّر في مكتبتك';

  @override
  String get newMeal => 'وجبة جديدة';

  @override
  String get nameAr => 'الاسم بالعربي';

  @override
  String get nameEn => 'الاسم بالإنجليزي';

  @override
  String get kcalLabel => 'السعرات';

  @override
  String get proteinLabel => 'بروتين (جم)';

  @override
  String get carbsLabel => 'كارب (جم)';

  @override
  String get fatLabel => 'دهون (جم)';

  @override
  String get addPhoto => 'ضيف صورة';

  @override
  String get changePhoto => 'غيّر الصورة';

  @override
  String get barcodeLabel => 'الباركود';

  @override
  String get barcodeLookup => 'دوّر';

  @override
  String get barcodeNotFound => 'مفيش منتج بالباركود ده.';

  @override
  String get barcodeFailed => 'البحث فشل. جرّب تاني.';

  @override
  String get fromCatalogue => 'من كتالوج الأكل';

  @override
  String get catalogueTitle => 'كتالوج الأكل';

  @override
  String get catalogueSearch => 'دوّر في الكتالوج';

  @override
  String get catalogueEmpty => 'مفيش نتايج بالكلمة دي.';

  @override
  String get mealSaved => 'الوجبة اتحفظت';

  @override
  String get mealsEmpty => 'مكتبتك فاضية. ضيف أول وجبة.';

  @override
  String get per100g => 'لكل 100 جم';

  @override
  String get mealNameRequired => 'اكتب اسم للوجبة الأول.';

  @override
  String get kcalRequired => 'اكتب السعرات.';

  @override
  String get numbersInvalid => 'فيه رقم مش مظبوط.';

  @override
  String get photoFailed => 'رفع الصورة فشل.';

  @override
  String get dataCredits => 'بيانات الأكل: USDA FoodData Central (CC0) و Open Food Facts (ODbL).';

  @override
  String kcalValue(String value) {
    return '$value سعرة';
  }

  @override
  String macroLine(String protein, String carbs, String fat) {
    return 'بروتين $protein · كارب $carbs · دهون $fat';
  }

  @override
  String get pickPhotoFirst => 'ضيف صورة للوجبة.';

  @override
  String get editMeal => 'عدّل الوجبة';

  @override
  String get chatTitle => 'الشات';

  @override
  String get chatHint => 'اكتب رسالة';

  @override
  String get chatSend => 'إرسال';

  @override
  String get chatFailed => 'الرسالة مبعتتش.';

  @override
  String get chatEmptyThread => 'لسه مفيش رسائل. ابدأ إنت.';

  @override
  String get conversationsEmpty => 'لسه مفيش محادثات. المحادثة بتفتح لما عميل يشترك معاك.';

  @override
  String chatNotLive(String time) {
    return 'مش لايف · آخر قراءة $time';
  }

  @override
  String get readReceipt => 'اتقرت';

  @override
  String unreadCount(int count) {
    return '$count جديد';
  }

  @override
  String get noMessagesYet => 'لسه مفيش رسائل';

  @override
  String get youPrefix => 'إنت: ';

  @override
  String chatWith(String name) {
    return 'الشات مع $name';
  }

  @override
  String get profileTitle => 'حسابي';

  @override
  String get coachRole => 'كوتش';

  @override
  String get headlineLabel => 'العنوان';

  @override
  String get bioLabel => 'نبذة';

  @override
  String get specialtyLabel => 'التخصص';

  @override
  String get cityLabel => 'المدينة';

  @override
  String get yearsLabel => 'سنين الخبرة';

  @override
  String get ratingLabel => 'التقييم';

  @override
  String get profileSaved => 'اتحفظ';

  @override
  String get language => 'اللغة';

  @override
  String get languageArabic => 'العربية';

  @override
  String get languageEnglish => 'English';

  @override
  String get accountSection => 'الحساب';

  @override
  String get publicSection => 'البروفايل العام';

  @override
  String get signOutConfirm => 'تخرج؟';

  @override
  String yearsUnit(int count) {
    return '$count سنة';
  }

  @override
  String clientsCountLabel(int count) {
    return '$count عميل';
  }

  @override
  String get notListed => 'مخفي من قائمة المدربين';

  @override
  String get listed => 'ظاهر في قائمة المدربين';

  @override
  String get sessionExpired => 'الجلسة خلصت. ادخل تاني.';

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
  String get weekdaySun => 'حد';

  @override
  String get todayShort => 'النهاردة';

  @override
  String get tomorrowShort => 'بكرة';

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
  String get mealBreakfast => 'فطار';

  @override
  String get mealLunch => 'غدا';

  @override
  String get mealDinner => 'عشا';

  @override
  String get mealSnack => 'سناك';

  @override
  String get fullNameLabel => 'الاسم';

  @override
  String get libraryCardTitle => 'البرامج والجلسات';

  @override
  String get libraryCardBody => 'كل برامجك وجلساتك في مكان واحد.';

  @override
  String get demoBadgeNote => 'تجريبي · مش بيتحفظ';

  @override
  String trainingWeekdays(String days) {
    return 'أيام التمرين: $days';
  }

  @override
  String get noTrainingDays => 'مفيش أيام تمرين متحددة';

  @override
  String get nutritionNumbers => 'الأرقام';

  @override
  String restSecondsShort(int n) {
    return '$n ث';
  }

  @override
  String macroProtein(String value) {
    return 'بروتين $value';
  }

  @override
  String macroCarbs(String value) {
    return 'كارب $value';
  }

  @override
  String macroFat(String value) {
    return 'دهون $value';
  }

  @override
  String weeksCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count أسبوع',
      many: '$count أسبوعًا',
      few: '$count أسابيع',
      two: 'أسبوعان',
      one: 'أسبوع واحد',
      zero: 'مفيش أسابيع',
    );
    return '$_temp0';
  }

  @override
  String tileClients(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'عملاء نشطين',
      many: 'عميل نشط',
      few: 'عملاء نشطين',
      two: 'عميلان نشطان',
      one: 'عميل نشط',
      zero: 'مفيش عملاء',
    );
    return '$_temp0';
  }

  @override
  String tileSessions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'جلسات النهاردة',
      many: 'جلسة النهاردة',
      few: 'جلسات النهاردة',
      two: 'جلستان النهاردة',
      one: 'جلسة النهاردة',
      zero: 'مفيش جلسات',
    );
    return '$_temp0';
  }

  @override
  String tileMessages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'رسائل جديدة',
      many: 'رسالة جديدة',
      few: 'رسائل جديدة',
      two: 'رسالتان جديدتان',
      one: 'رسالة جديدة',
      zero: 'مفيش رسائل',
    );
    return '$_temp0';
  }

  @override
  String tileMeals(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'وجبات في المكتبة',
      many: 'وجبة في المكتبة',
      few: 'وجبات في المكتبة',
      two: 'وجبتان في المكتبة',
      one: 'وجبة في المكتبة',
      zero: 'مفيش وجبات',
    );
    return '$_temp0';
  }

  @override
  String countSessionsWeek(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count جلسة الأسبوع ده',
      many: '$count جلسة الأسبوع ده',
      few: '$count جلسات الأسبوع ده',
      two: 'جلستان الأسبوع ده',
      one: 'جلسة واحدة الأسبوع ده',
      zero: 'مفيش جلسات',
    );
    return '$_temp0';
  }

  @override
  String countUnread(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count رسالة جديدة',
      many: '$count رسالة جديدة',
      few: '$count رسائل جديدة',
      two: 'رسالتان جديدتان',
      one: 'رسالة واحدة جديدة',
      zero: 'مفيش رسائل جديدة',
    );
    return '$_temp0';
  }

  @override
  String get coachOnboardingOneA => 'كل عميل';

  @override
  String get coachOnboardingOneB => 'في مكان واحد';

  @override
  String get coachOnboardingOneBody => 'برامج وجلسات وإجابات،\nلكل اللي بتدرّبهم';

  @override
  String get coachOnboardingTwoA => 'اكتب';

  @override
  String get coachOnboardingTwoB => 'البرنامج';

  @override
  String get coachOnboardingTwoBody => 'جلسات ووجبات، تجهزهم\nفي دقيقة';

  @override
  String get coachOnboardingThreeA => 'خليك';

  @override
  String get coachOnboardingThreeB => 'جوه الشغل';

  @override
  String get coachOnboardingThreeBody => 'الشات والتقدّم،\nعلى شاشة واحدة';

  @override
  String get coachOnboardingFinish => 'يلا نبدأ';

  @override
  String get coachOnboardingNext => 'الخطوة الجاية';

  @override
  String get coachOnboardingSkip => 'تخطي';

  @override
  String get pendingApproval => 'حسابك في انتظار موافقة الأدمن';

  @override
  String get pendingApprovalBody => 'تطبيق الكوتش بيفتح بعد ما الأدمن يوافق على حسابك. جرّب تاني بعد كده، أو ادخل تاني بعدين.';

  @override
  String get applicationRejectedTitle => 'طلبك ما اتوافقش عليه.';

  @override
  String get applicationRejectedBody => 'ادخل بحساب تاني، أو كلّم الأدمن تسأله إيه اللي محتاج يتصلح.';

  @override
  String get checkAgain => 'اتأكد تاني';

  @override
  String get statusDraft => 'لسه ما اتبعتش';

  @override
  String get statusPending => 'قيد المراجعة';

  @override
  String get statusApproved => 'تمت الموافقة';

  @override
  String get statusRejected => 'مرفوض';

  @override
  String get submittedOn => 'اتبعت في';

  @override
  String get exerciseNameHint => 'بنش برس';

  @override
  String get mealNameHint => 'فراخ ورز';

  @override
  String get signInMissingFields => 'اكتب الإيميل والباسورد.';

  @override
  String get reviewNoteLabel => 'ملاحظة الأدمن';

  @override
  String get reapplyLine => 'لو عايز تحاول تاني، كلّم الأدمن.';

  @override
  String get alreadyHaveAccount => 'عندك حساب بالفعل؟';

  @override
  String get becomeCoachBody => 'اجذب عملاءك بالطريقة اللي تناسبك. اعمل الخطط، حدد سعرك، وسيب الباقي على التطبيق.';

  @override
  String get bio => 'عنك';

  @override
  String get bioHint => 'بتدرّب إزاي ومين';

  @override
  String get certifications => 'الشهادات';

  @override
  String get change => 'تغيير';

  @override
  String get chooseCountry => 'اختار دولتك';

  @override
  String get coachBenefit1Body => 'صمّم خطط تمرين لعملائك';

  @override
  String get coachBenefit1Title => 'اعمل برامج مخصوصة';

  @override
  String get coachBenefit2Body => 'تابع التقدم والأداء';

  @override
  String get coachBenefit2Title => 'دير عملاءك';

  @override
  String get coachBenefit3Body => 'اوصل لناس أكتر وكبّر اسمك';

  @override
  String get coachBenefit3Title => 'كبّر مجتمعك';

  @override
  String get coachHeroLine1 => 'ابقى';

  @override
  String get coachHeroLine2 => 'مدرب';

  @override
  String get coachRegistration => 'تسجيل مدرب';

  @override
  String get confirmAction => 'تأكيد';

  @override
  String get country => 'الدولة';

  @override
  String get dateOfBirth => 'تاريخ الميلاد';

  @override
  String get documentAttached => 'الإيصال مرفوع';

  @override
  String get emailAddress => 'البريد الإلكتروني';

  @override
  String get fullName => 'الاسم بالكامل';

  @override
  String get goToLogin => 'روح لتسجيل الدخول';

  @override
  String get login => 'تسجيل الدخول';

  @override
  String get nextStep => 'الخطوة التالية';

  @override
  String get personalInformation => 'المعلومات الشخصية';

  @override
  String get phone => 'رقم الموبايل';

  @override
  String get professionalInformation => 'المعلومات المهنية';

  @override
  String get receiptReady => 'جاهز للإرسال مع الطلب';

  @override
  String get registerAsCoach => 'سجّل كمدرب';

  @override
  String get searchCountries => 'ابحث عن دولة';

  @override
  String get skip => 'تخطي';

  @override
  String get specialities => 'التخصصات';

  @override
  String get stepPersonal => 'بياناتك';

  @override
  String get stepProfessional => 'خبرتك';

  @override
  String get stepVerification => 'التحقق';

  @override
  String get submitApplication => 'ابعت للمراجعة';

  @override
  String get successLine1 => 'تم';

  @override
  String get successLine2 => 'التسجيل!';

  @override
  String get tellUsAboutYourself => 'احكيلنا عن نفسك';

  @override
  String get tellUsWhatYouCoach => 'بتدرّب إيه؟';

  @override
  String get underReview => 'طلبك تحت المراجعة. هتقدر تدخل بعد ما الأدمن يوافق عليه.';

  @override
  String get uploadDocument => 'ارفع صورة الإيصال';

  @override
  String get uploadingDocument => 'بيترفع...';

  @override
  String get verificationBody => 'ارفع صورة إيصال التحويل الخاص بالاشتراك. الأدمن بيراجعها قبل ما يتم قبول حسابك.';

  @override
  String get verificationTitle => 'إيصال الدفع';

  @override
  String get yearsExperience => 'سنين الخبرة';

  @override
  String get createCoachAccount => 'اعمل حساب الكوتش بتاعك';

  @override
  String get createCoachAccountBody => 'هتدخل بيه بعد ما الأدمن يوافق على حسابك.';

  @override
  String get confirmEmailThenSignIn => 'أكّد الإيميل بتاعك، وبعدها ادخل.';

  @override
  String get password => 'الباسورد';

  @override
  String get continueLabel => 'كمّل';

  @override
  String get specialityStrength => 'قوة';

  @override
  String get specialityFatLoss => 'تنشيف';

  @override
  String get specialityMobility => 'مرونة';

  @override
  String get specialityHiit => 'هاي إنتنسيتي';

  @override
  String get specialityBodybuilding => 'بادي بلدنج';

  @override
  String get specialityPowerlifting => 'باور لفتنج';

  @override
  String get specialityHomeTraining => 'تمرين في البيت';

  @override
  String get specialityPostpartum => 'ما بعد الولادة';

  @override
  String get countryEgypt => 'مصر';

  @override
  String get countrySaudiArabia => 'السعودية';

  @override
  String get countryUnitedArabEmirates => 'الإمارات';

  @override
  String get countryKuwait => 'الكويت';

  @override
  String get countryQatar => 'قطر';

  @override
  String get countryJordan => 'الأردن';

  @override
  String get countryBahrain => 'البحرين';

  @override
  String get countryOman => 'عمان';

  @override
  String get countryMorocco => 'المغرب';

  @override
  String get countryTunisia => 'تونس';

  @override
  String get countryAlgeria => 'الجزائر';

  @override
  String get countryOther => 'دولة تانية';

  @override
  String get forgotPassword => 'نسيت كلمة السر؟';

  @override
  String get forgotTitle => 'استعادة كلمة السر';

  @override
  String get forgotBody => 'اكتب البريد الإلكتروني المسجل عندنا وهنبعتلك كود من ٦ أرقام.';

  @override
  String get sendCode => 'ابعت الكود';

  @override
  String get resetTitle => 'اختر كلمة سر جديدة';

  @override
  String get resetCodeLabel => 'الكود المكوّن من ٦ أرقام';

  @override
  String get newPasswordLabel => 'كلمة السر الجديدة';

  @override
  String get resetAction => 'احفظ وادخل';

  @override
  String get resetDone => 'تم تحديث كلمة السر. بنفتح حسابك.';

  @override
  String get resetCodeRejected => 'الكود غلط أو انتهت صلاحيته.';

  @override
  String get resetEmailFailed => 'معرفناش نبعت الكود. جرّب تاني.';

  @override
  String get resetPasswordTooShort => 'كلمة السر لازم ٦ حروف على الأقل.';

  @override
  String get resetEnterEmail => 'اكتب بريد إلكتروني صحيح.';
}
