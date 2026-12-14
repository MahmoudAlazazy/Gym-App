import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'FIT CLUB Coach';

  @override
  String get navHome => 'Home';

  @override
  String get navClients => 'Clients';

  @override
  String get navMeals => 'Meals';

  @override
  String get navChat => 'Chat';

  @override
  String get navProfile => 'Profile';

  @override
  String get signInTitle => 'Coach sign-in';

  @override
  String get signInSubtitle => 'Sign in with your coach account.';

  @override
  String get emailLabel => 'Email';

  @override
  String get passwordLabel => 'Password';

  @override
  String get signIn => 'Sign in';

  @override
  String get signingIn => 'Signing in…';

  @override
  String get signInFailed => 'Sign-in failed. Check the email and the password.';

  @override
  String get signOut => 'Sign out';

  @override
  String get notCoachTitle => 'This is not a coach account';

  @override
  String get notCoachBody => 'The coach app opens for a coach account only. Sign in with the account you coach with.';

  @override
  String get backToSignIn => 'Back to sign-in';

  @override
  String get demoBadge => 'DEMO';

  @override
  String get demoNote => 'No backend is connected: these are sample rows and nothing is saved.';

  @override
  String get loadErrorTitle => 'Couldn\'t load';

  @override
  String get loadErrorBody => 'The read did not come back. Try again.';

  @override
  String get retry => 'Try again';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonSave => 'Save';

  @override
  String get commonDelete => 'Delete';

  @override
  String get commonAdd => 'Add';

  @override
  String get commonClose => 'Close';

  @override
  String get commonDone => 'Done';

  @override
  String get today => 'Today';

  @override
  String get tomorrow => 'Tomorrow';

  @override
  String get yesterday => 'Yesterday';

  @override
  String get homeTitle => 'Dashboard';

  @override
  String homeGreeting(String name) {
    return 'Welcome, $name';
  }

  @override
  String get statClients => 'Active clients';

  @override
  String get statToday => 'Sessions today';

  @override
  String get statUnread => 'Unread messages';

  @override
  String get statMeals => 'Meals in the library';

  @override
  String get todaySessions => 'Today\'s sessions';

  @override
  String get todayEmpty => 'Nothing is scheduled for today.';

  @override
  String get quickActions => 'Shortcuts';

  @override
  String get quickAssign => 'Assign a session';

  @override
  String get quickProgram => 'New program';

  @override
  String get quickMeal => 'New meal';

  @override
  String get quickChat => 'Open chat';

  @override
  String get nextUp => 'Next up';

  @override
  String get clientsTitle => 'Clients';

  @override
  String get clientsSearch => 'Search a client';

  @override
  String get clientsEmpty => 'No client has an active subscription yet. This fills in when someone subscribes to you.';

  @override
  String get noSearchResults => 'Nothing matches that.';

  @override
  String get sessionsThisWeek => 'Sessions this week';

  @override
  String weekOfProgram(int week, int weeks) {
    return 'Week $week of $weeks';
  }

  @override
  String get noProgramYet => 'No program assigned yet';

  @override
  String get clientNoName => 'No name';

  @override
  String get clientDetailTitle => 'Client';

  @override
  String get fromQuestionnaire => 'From the questionnaire';

  @override
  String get injuriesMedical => 'Injuries and medical';

  @override
  String get nothingReported => 'Nothing reported.';

  @override
  String get currentProgram => 'Current program';

  @override
  String get upcomingSessions => 'Upcoming sessions';

  @override
  String get noUpcoming => 'Nothing scheduled ahead.';

  @override
  String get recentMeals => 'Meal check-ins';

  @override
  String get noMealsYet => 'No meal check-ins yet.';

  @override
  String get assignSession => 'Assign a session';

  @override
  String get openChat => 'Open chat';

  @override
  String get noAnswersYet => 'He has not filled the questionnaire yet, so there is nothing to build a plan from.';

  @override
  String get answersDraft => 'He has not finished the questionnaire yet.';

  @override
  String get goal => 'Goal';

  @override
  String get level => 'Level';

  @override
  String get daysPerWeek => 'Days per week';

  @override
  String get place => 'Trains at';

  @override
  String get weightKg => 'Weight';

  @override
  String get heightCm => 'Height';

  @override
  String get age => 'Age';

  @override
  String get preferredTime => 'Preferred time';

  @override
  String get notAnswered => 'Not answered';

  @override
  String kgUnit(String value) {
    return '$value kg';
  }

  @override
  String cmUnit(String value) {
    return '$value cm';
  }

  @override
  String get goalLoseWeight => 'Lose weight';

  @override
  String get goalBuildMuscle => 'Build muscle';

  @override
  String get goalGetInShape => 'Get in shape';

  @override
  String get goalGeneralFitness => 'General fitness';

  @override
  String get levelBeginner => 'Beginner';

  @override
  String get levelIntermediate => 'Intermediate';

  @override
  String get levelAdvanced => 'Advanced';

  @override
  String get placeGym => 'At the gym';

  @override
  String get placeHome => 'At home';

  @override
  String get timeMorning => 'Morning';

  @override
  String get timeAfternoon => 'Afternoon';

  @override
  String get timeEvening => 'Evening';

  @override
  String get planLabel => 'Plan';

  @override
  String get phoneLabel => 'Phone';

  @override
  String joinedOn(String when) {
    return 'Joined $when';
  }

  @override
  String lastTrained(String when) {
    return 'Last session $when';
  }

  @override
  String get programsTitle => 'Programs';

  @override
  String get newProgram => 'New program';

  @override
  String get programName => 'Program name';

  @override
  String get weeksLabel => 'Weeks';

  @override
  String get notesLabel => 'Notes';

  @override
  String get programDays => 'Days';

  @override
  String get weekWord => 'Week';

  @override
  String weekLabel(int n) {
    return 'Week $n';
  }

  @override
  String get restDay => 'Rest';

  @override
  String get pickSession => 'Pick a session';

  @override
  String get makeRest => 'Make it a rest day';

  @override
  String get programSaved => 'Program saved';

  @override
  String get saveFailed => 'Couldn\'t save';

  @override
  String get programsEmpty => 'No programs yet. Build one and it shows here.';

  @override
  String get deleteProgram => 'Delete program';

  @override
  String get confirmDeleteTitle => 'Delete this?';

  @override
  String get confirmDeleteBody => 'It is removed for good.';

  @override
  String assignedClients(int count) {
    return 'Assigned to $count';
  }

  @override
  String programDaysCount(int count) {
    return '$count training days';
  }

  @override
  String get programTitleRequired => 'Give the program a name first.';

  @override
  String get daysUnset => 'No days set yet.';

  @override
  String get editProgram => 'Edit program';

  @override
  String get sessionsTitle => 'Sessions';

  @override
  String get newSession => 'New session';

  @override
  String get sessionName => 'Session name';

  @override
  String get descriptionLabel => 'Description';

  @override
  String get minutesLabel => 'Minutes';

  @override
  String get exercisesTitle => 'Exercises';

  @override
  String get addExercise => 'Add an exercise';

  @override
  String get exerciseName => 'Exercise name';

  @override
  String get setsLabel => 'Sets';

  @override
  String get repsLabel => 'Reps';

  @override
  String get restSeconds => 'Rest (seconds)';

  @override
  String get noExercisesYet => 'No exercises yet.';

  @override
  String get sessionSaved => 'Session saved';

  @override
  String get sessionsEmpty => 'No sessions yet. Build one and it shows here.';

  @override
  String exerciseCount(int count) {
    return '$count exercises';
  }

  @override
  String setsCount(int count) {
    return '$count sets';
  }

  @override
  String get deleteSession => 'Delete session';

  @override
  String get sessionTitleRequired => 'Give the session a name first.';

  @override
  String get exerciseRequired => 'Add at least one exercise.';

  @override
  String get editSession => 'Edit session';

  @override
  String assignmentsThisWeek(int count) {
    return '$count this week';
  }

  @override
  String get assignTitle => 'Assign to a client';

  @override
  String get pickClient => 'Pick a client';

  @override
  String get pickDate => 'Pick a date';

  @override
  String get assignDone => 'Assigned to the client';

  @override
  String get assignFailed => 'Couldn\'t assign it';

  @override
  String get noSessionsToAssign => 'Build a session first, then assign it.';

  @override
  String get noClientsToAssign => 'You have no active clients yet.';

  @override
  String get assign => 'Assign';

  @override
  String get mealsTitle => 'Meal library';

  @override
  String get mealsSearch => 'Search your library';

  @override
  String get newMeal => 'New meal';

  @override
  String get nameAr => 'Arabic name';

  @override
  String get nameEn => 'English name';

  @override
  String get kcalLabel => 'Calories (kcal)';

  @override
  String get proteinLabel => 'Protein (g)';

  @override
  String get carbsLabel => 'Carbs (g)';

  @override
  String get fatLabel => 'Fat (g)';

  @override
  String get addPhoto => 'Add a photo';

  @override
  String get changePhoto => 'Change the photo';

  @override
  String get barcodeLabel => 'Barcode';

  @override
  String get barcodeLookup => 'Look up';

  @override
  String get barcodeNotFound => 'No product with this barcode.';

  @override
  String get barcodeFailed => 'The lookup failed. Try again.';

  @override
  String get fromCatalogue => 'From the food catalogue';

  @override
  String get catalogueTitle => 'Food catalogue';

  @override
  String get catalogueSearch => 'Search the catalogue';

  @override
  String get catalogueEmpty => 'Nothing matches that.';

  @override
  String get mealSaved => 'Meal saved';

  @override
  String get mealsEmpty => 'Your library is empty. Add the first meal.';

  @override
  String get per100g => 'per 100 g';

  @override
  String get mealNameRequired => 'Give the meal a name first.';

  @override
  String get kcalRequired => 'Enter the calories.';

  @override
  String get numbersInvalid => 'One of the numbers is not a number.';

  @override
  String get photoFailed => 'Couldn\'t upload the photo.';

  @override
  String get dataCredits => 'Food data: USDA FoodData Central (CC0) and Open Food Facts (ODbL).';

  @override
  String kcalValue(String value) {
    return '$value kcal';
  }

  @override
  String macroLine(String protein, String carbs, String fat) {
    return 'P $protein · C $carbs · F $fat';
  }

  @override
  String get pickPhotoFirst => 'Add a photo of the meal.';

  @override
  String get editMeal => 'Edit meal';

  @override
  String get chatTitle => 'Chat';

  @override
  String get chatHint => 'Write a message';

  @override
  String get chatSend => 'Send';

  @override
  String get chatFailed => 'The message did not send.';

  @override
  String get chatEmptyThread => 'No messages yet. Say the first word.';

  @override
  String get conversationsEmpty => 'No conversations yet. A thread opens when a client subscribes to you.';

  @override
  String chatNotLive(String time) {
    return 'Not live · last read $time';
  }

  @override
  String get readReceipt => 'Read';

  @override
  String unreadCount(int count) {
    return '$count new';
  }

  @override
  String get noMessagesYet => 'No messages yet';

  @override
  String get youPrefix => 'You: ';

  @override
  String chatWith(String name) {
    return 'Chat with $name';
  }

  @override
  String get profileTitle => 'My account';

  @override
  String get coachRole => 'Coach';

  @override
  String get headlineLabel => 'Headline';

  @override
  String get bioLabel => 'About';

  @override
  String get specialtyLabel => 'Specialty';

  @override
  String get cityLabel => 'City';

  @override
  String get yearsLabel => 'Years of experience';

  @override
  String get ratingLabel => 'Rating';

  @override
  String get profileSaved => 'Saved';

  @override
  String get language => 'Language';

  @override
  String get languageArabic => 'العربية';

  @override
  String get languageEnglish => 'English';

  @override
  String get accountSection => 'Account';

  @override
  String get publicSection => 'Public coach profile';

  @override
  String get signOutConfirm => 'Sign out?';

  @override
  String yearsUnit(int count) {
    return '$count years';
  }

  @override
  String clientsCountLabel(int count) {
    return '$count clients';
  }

  @override
  String get notListed => 'Hidden from the coach list';

  @override
  String get listed => 'Shown in the coach list';

  @override
  String get sessionExpired => 'Your session ended. Sign in again.';

  @override
  String get weekdayMon => 'Mon';

  @override
  String get weekdayTue => 'Tue';

  @override
  String get weekdayWed => 'Wed';

  @override
  String get weekdayThu => 'Thu';

  @override
  String get weekdayFri => 'Fri';

  @override
  String get weekdaySat => 'Sat';

  @override
  String get weekdaySun => 'Sun';

  @override
  String get todayShort => 'Today';

  @override
  String get tomorrowShort => 'Tomorrow';

  @override
  String get month1 => 'January';

  @override
  String get month2 => 'February';

  @override
  String get month3 => 'March';

  @override
  String get month4 => 'April';

  @override
  String get month5 => 'May';

  @override
  String get month6 => 'June';

  @override
  String get month7 => 'July';

  @override
  String get month8 => 'August';

  @override
  String get month9 => 'September';

  @override
  String get month10 => 'October';

  @override
  String get month11 => 'November';

  @override
  String get month12 => 'December';

  @override
  String get mealBreakfast => 'Breakfast';

  @override
  String get mealLunch => 'Lunch';

  @override
  String get mealDinner => 'Dinner';

  @override
  String get mealSnack => 'Snack';

  @override
  String get fullNameLabel => 'Full name';

  @override
  String get libraryCardTitle => 'Programs and sessions';

  @override
  String get libraryCardBody => 'Every program and session you wrote, in one place.';

  @override
  String get demoBadgeNote => 'DEMO · not saved';

  @override
  String trainingWeekdays(String days) {
    return 'Training days: $days';
  }

  @override
  String get noTrainingDays => 'No training days set';

  @override
  String get nutritionNumbers => 'Numbers';

  @override
  String restSecondsShort(int n) {
    return '${n}s';
  }

  @override
  String macroProtein(String value) {
    return 'P $value';
  }

  @override
  String macroCarbs(String value) {
    return 'C $value';
  }

  @override
  String macroFat(String value) {
    return 'F $value';
  }

  @override
  String weeksCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count weeks',
      one: '1 week',
      zero: 'No weeks',
    );
    return '$_temp0';
  }

  @override
  String tileClients(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Active clients',
      one: 'Active client',
      zero: 'No active clients',
    );
    return '$_temp0';
  }

  @override
  String tileSessions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Sessions today',
      one: 'Session today',
      zero: 'No sessions today',
    );
    return '$_temp0';
  }

  @override
  String tileMessages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'New messages',
      one: 'New message',
      zero: 'No new messages',
    );
    return '$_temp0';
  }

  @override
  String tileMeals(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Meals in the library',
      one: 'Meal in the library',
      zero: 'No meals',
    );
    return '$_temp0';
  }

  @override
  String countSessionsWeek(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sessions this week',
      one: '1 session this week',
      zero: 'No sessions this week',
    );
    return '$_temp0';
  }

  @override
  String countUnread(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count new messages',
      one: '1 new message',
      zero: 'No new messages',
    );
    return '$_temp0';
  }

  @override
  String get coachOnboardingOneA => 'EVERY CLIENT';

  @override
  String get coachOnboardingOneB => 'IN ONE PLACE';

  @override
  String get coachOnboardingOneBody => 'Programs, sessions and answers,\nfor everyone you coach';

  @override
  String get coachOnboardingTwoA => 'BUILD THE';

  @override
  String get coachOnboardingTwoB => 'PROGRAM';

  @override
  String get coachOnboardingTwoBody => 'Sessions and meals, put together\nin a minute';

  @override
  String get coachOnboardingThreeA => 'STAY IN';

  @override
  String get coachOnboardingThreeB => 'THE WORK';

  @override
  String get coachOnboardingThreeBody => 'Their chat, their progress,\none screen';

  @override
  String get coachOnboardingFinish => 'GET STARTED';

  @override
  String get coachOnboardingNext => 'NEXT';

  @override
  String get coachOnboardingSkip => 'Skip';

  @override
  String get pendingApproval => 'Your account is waiting for admin approval.';

  @override
  String get pendingApprovalBody => 'The coach app opens once the admin approves your account. Check again after that, or sign in again later.';

  @override
  String get applicationRejectedTitle => 'Your coach application was not approved.';

  @override
  String get applicationRejectedBody => 'Sign in with another account, or contact the admin to ask what to fix.';

  @override
  String get checkAgain => 'Check again';

  @override
  String get statusDraft => 'Not submitted yet';

  @override
  String get statusPending => 'Pending review';

  @override
  String get statusApproved => 'Approved';

  @override
  String get statusRejected => 'Rejected';

  @override
  String get submittedOn => 'Sent';

  @override
  String get exerciseNameHint => 'Bench Press';

  @override
  String get mealNameHint => 'Chicken and rice';

  @override
  String get signInMissingFields => 'Enter your email and password.';

  @override
  String get reviewNoteLabel => 'NOTE FROM THE ADMIN';

  @override
  String get reapplyLine => 'If you want to try again, contact the admin.';

  @override
  String get alreadyHaveAccount => 'Already have an account?';

  @override
  String get becomeCoachBody => 'Train clients on your own terms. Build the plans, set your price, and let the app handle the rest.';

  @override
  String get bio => 'About you';

  @override
  String get bioHint => 'How you coach, who you train';

  @override
  String get certifications => 'Certifications';

  @override
  String get change => 'Change';

  @override
  String get chooseCountry => 'Choose your country';

  @override
  String get coachBenefit1Body => 'Design workout plans for your clients';

  @override
  String get coachBenefit1Title => 'Create Custom Programs';

  @override
  String get coachBenefit2Body => 'Track progress and performance';

  @override
  String get coachBenefit2Title => 'Manage Your Clients';

  @override
  String get coachBenefit3Body => 'Reach more people and grow your brand';

  @override
  String get coachBenefit3Title => 'Grow Your Community';

  @override
  String get coachHeroLine1 => 'BECOME A';

  @override
  String get coachHeroLine2 => 'COACH';

  @override
  String get coachRegistration => 'Coach Registration';

  @override
  String get confirmAction => 'Confirm';

  @override
  String get country => 'Country';

  @override
  String get dateOfBirth => 'Date of Birth';

  @override
  String get documentAttached => 'Receipt attached';

  @override
  String get emailAddress => 'Email Address';

  @override
  String get fullName => 'Full name';

  @override
  String get goToLogin => 'Go to Login';

  @override
  String get login => 'Login';

  @override
  String get nextStep => 'Next Step';

  @override
  String get personalInformation => 'Personal Information';

  @override
  String get phone => 'Phone';

  @override
  String get professionalInformation => 'Professional Information';

  @override
  String get receiptReady => 'Ready to send with your application';

  @override
  String get registerAsCoach => 'Register as a Coach';

  @override
  String get searchCountries => 'Search for a country';

  @override
  String get skip => 'Skip';

  @override
  String get specialities => 'Specialities';

  @override
  String get stepPersonal => 'Personal Info';

  @override
  String get stepProfessional => 'Professional Info';

  @override
  String get stepVerification => 'Verification';

  @override
  String get submitApplication => 'Submit for review';

  @override
  String get successLine1 => 'Registration';

  @override
  String get successLine2 => 'Successful!';

  @override
  String get tellUsAboutYourself => 'Tell us about yourself';

  @override
  String get tellUsWhatYouCoach => 'What do you coach?';

  @override
  String get underReview => 'Your application is under review. You will get in once the admin approves it.';

  @override
  String get uploadDocument => 'Upload the receipt photo';

  @override
  String get uploadingDocument => 'Uploading...';

  @override
  String get verificationBody => 'Upload a picture of the transfer receipt for your subscription. The admin reviews it before your account is approved.';

  @override
  String get verificationTitle => 'Payment receipt';

  @override
  String get yearsExperience => 'Years of experience';

  @override
  String get createCoachAccount => 'Create your coach account';

  @override
  String get createCoachAccountBody => 'You will use this to sign in once the admin approves you.';

  @override
  String get confirmEmailThenSignIn => 'Confirm your email, then sign in.';

  @override
  String get password => 'Password';

  @override
  String get continueLabel => 'Continue';

  @override
  String get specialityStrength => 'Strength';

  @override
  String get specialityFatLoss => 'Fat loss';

  @override
  String get specialityMobility => 'Mobility';

  @override
  String get specialityHiit => 'HIIT';

  @override
  String get specialityBodybuilding => 'Bodybuilding';

  @override
  String get specialityPowerlifting => 'Powerlifting';

  @override
  String get specialityHomeTraining => 'Home training';

  @override
  String get specialityPostpartum => 'Postpartum';

  @override
  String get countryEgypt => 'Egypt';

  @override
  String get countrySaudiArabia => 'Saudi Arabia';

  @override
  String get countryUnitedArabEmirates => 'United Arab Emirates';

  @override
  String get countryKuwait => 'Kuwait';

  @override
  String get countryQatar => 'Qatar';

  @override
  String get countryJordan => 'Jordan';

  @override
  String get countryBahrain => 'Bahrain';

  @override
  String get countryOman => 'Oman';

  @override
  String get countryMorocco => 'Morocco';

  @override
  String get countryTunisia => 'Tunisia';

  @override
  String get countryAlgeria => 'Algeria';

  @override
  String get countryOther => 'Other';

  @override
  String get forgotPassword => 'Forgot your password?';

  @override
  String get forgotTitle => 'Reset your password';

  @override
  String get forgotBody => 'Enter the email on your coach account and we will send a six-digit code.';

  @override
  String get sendCode => 'Send the code';

  @override
  String get resetTitle => 'Choose a new password';

  @override
  String get resetCodeLabel => 'Six-digit code';

  @override
  String get newPasswordLabel => 'New password';

  @override
  String get resetAction => 'Save and sign in';

  @override
  String get resetDone => 'Password updated. Opening your account.';

  @override
  String get resetCodeRejected => 'That code is wrong or has expired.';

  @override
  String get resetEmailFailed => 'We could not send the code. Try again.';

  @override
  String get resetPasswordTooShort => 'The password needs at least 6 characters.';

  @override
  String get resetEnterEmail => 'Enter a valid email address.';
}
