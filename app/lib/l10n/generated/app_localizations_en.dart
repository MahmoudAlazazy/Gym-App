// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'FIT CLUB';

  @override
  String get navPlans => 'Plans';

  @override
  String get navProgress => 'Progress';

  @override
  String get navChat => 'Chat';

  @override
  String get navClients => 'Clients';

  @override
  String get navHome => 'Home';

  @override
  String get navPlan => 'Plan';

  @override
  String get navExercises => 'Exercises';

  @override
  String get navProfile => 'Profile';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonSave => 'Save';

  @override
  String get commonDone => 'Done';

  @override
  String get commonRetry => 'Try again';

  @override
  String get demoBadge => 'DEMO - not saved';

  @override
  String get demoFinishNote => 'Demo mode: nothing was saved.';

  @override
  String get exercisesTitle => 'Exercises';

  @override
  String get exercisesSearch => 'Search exercises';

  @override
  String get exercisesBodyPart => 'Body part';

  @override
  String get exercisesEquipment => 'Equipment';

  @override
  String get exercisesAny => 'Any';

  @override
  String get exercisesClear => 'Clear';

  @override
  String get exercisesEmpty => 'No exercise matches that.';

  @override
  String get sessionLogEmpty =>
      'There are no exercises in this session yet. Your coach has not added them.';

  @override
  String get clientNameFallback => 'Unnamed client';

  @override
  String get macroProtein => 'Protein';

  @override
  String get macroCarb => 'Carbs';

  @override
  String get macroFat => 'Fat';

  @override
  String get targetsWhyBody =>
      'Energy = weight x (30 + 0.9 per training day), then the goal moves it (lose 20% off, get in shape 10% off, build 10% on). Protein is 2.0 g per kg when cutting and 1.8 otherwise, fat is 25% of the calories, carbohydrate is the rest.';

  @override
  String targetsWeightFallback(int kg) {
    return '$kg kg (no weight on file, so 75 kg)';
  }

  @override
  String get exercisesError => 'Could not load the catalogue.';

  @override
  String exercisesShown(int count) {
    return '$count shown';
  }

  @override
  String get musclesWorked => 'MUSCLES WORKED';

  @override
  String get howToDoIt => 'HOW TO DO IT';

  @override
  String get front => 'Front';

  @override
  String get back => 'Back';

  @override
  String get language => 'Language';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageArabic => 'Arabic';

  @override
  String get foodSearchTitle => 'Add from the food catalogue';

  @override
  String get foodSearchHint => 'Search a food';

  @override
  String get foodSearchPrompt =>
      'Type at least two letters: the search is the club\'s own food catalogue.';

  @override
  String get foodSearchEmpty => 'Nothing in the catalogue matches that.';

  @override
  String get foodSearchFailed => 'The catalogue did not answer. Try again.';

  @override
  String get foodLogFailed => 'That could not be saved to your day. Try again.';

  @override
  String foodPer100(int kcal) {
    return '$kcal kcal / 100 g';
  }

  @override
  String foodMacros(int protein, int carbs, int fat) {
    return 'P $protein · C $carbs · F $fat';
  }

  @override
  String get foodGrams => 'Grams';

  @override
  String get foodAddToDay => 'Add to my day';

  @override
  String get foodSearchRow => 'Add from the food catalogue';

  @override
  String get foodSearchRowBody => 'Real foods, with their calories and macros';

  @override
  String get planMealsRow => 'Your coach\'s meals';

  @override
  String get planMealsRowBody => 'Follow the plan he sent you';

  @override
  String get membershipHeldTitle => 'Your membership';

  @override
  String get membershipRenewsOn => 'Renews on';

  @override
  String get membershipCancel => 'Cancel membership';

  @override
  String get membershipCancelTitle => 'Cancel your membership?';

  @override
  String get membershipCancelBody =>
      'It ends now, not at the end of the period you paid for: the rest of your time with this coach is gone, and he stops seeing you as a client. To come back you subscribe again with a new receipt. There is no undo.';

  @override
  String get membershipCancelConfirm => 'Cancel it';

  @override
  String get membershipCancelFailed =>
      'The membership could not be cancelled just now. Try again.';

  @override
  String get mealCheckIn => 'MEAL CHECK-IN';

  @override
  String get slotBreakfast => 'Breakfast';

  @override
  String get slotLunch => 'Lunch';

  @override
  String get slotDinner => 'Dinner';

  @override
  String get slotSnack => 'Snack';

  @override
  String get nothingLogged => 'Nothing logged yet';

  @override
  String get swapFood => 'Swap';

  @override
  String get gramsUnit => 'g';

  @override
  String get addFood => 'Add food';

  @override
  String get addPhoto => 'Add a photo';

  @override
  String get ownNumbers => 'your own numbers';

  @override
  String get noTargetYet => 'No target set yet';

  @override
  String get noDemoYet => 'No demo yet';

  @override
  String get coachCanUpload => 'Your coach can upload one';

  @override
  String get minimize => 'Minimize';

  @override
  String get tapToPlay => 'tap to play';

  @override
  String get play => 'play';

  @override
  String get coachPrefix => 'Coach:';

  @override
  String get caloriesLabel => 'Calories';

  @override
  String get caloriesHint => '0';

  @override
  String get fromCoachLibrary => 'From your coach';

  @override
  String get receiptSent => 'Sent';

  @override
  String get receiptDelivered => 'Delivered';

  @override
  String get receiptRead => 'Read';

  @override
  String get receiptNotSent => 'Not sent yet';

  @override
  String get mealType => 'Meal type';

  @override
  String get retake => 'Retake';

  @override
  String get notes => 'Notes';

  @override
  String get notesHint => 'Post-workout lunch - 550 kcal';

  @override
  String mealCheckInChat(Object calories, Object note, Object slot) {
    return 'Meal check-in · $slot\n$calories kcal\n$note';
  }

  @override
  String get sendMealToCoach => 'Send Meal to Coach';

  @override
  String get addPhotoPrompt => 'Add a photo of the meal';

  @override
  String get changePhoto => 'Change photo';

  @override
  String get becomeCoachTitle => 'Become a Coach';

  @override
  String get becomeCoachBody =>
      'Train clients on your own terms. Build the plans, set your price, and let the app handle the rest.';

  @override
  String get registerAsCoach => 'Register as a Coach';

  @override
  String get coachRegistration => 'Coach Registration';

  @override
  String get stepPersonal => 'Personal Info';

  @override
  String get stepProfessional => 'Professional Info';

  @override
  String get stepVerification => 'Verification';

  @override
  String get fullName => 'Full name';

  @override
  String get phone => 'Phone';

  @override
  String get specialities => 'Specialities';

  @override
  String get yearsExperience => 'Years of experience';

  @override
  String get certifications => 'Certifications';

  @override
  String get bio => 'About you';

  @override
  String get bioHint => 'How you coach, who you train';

  @override
  String get verificationTitle => 'Payment receipt';

  @override
  String get verificationBody =>
      'Upload a picture of the transfer receipt for your subscription. The admin reviews it before your account is approved.';

  @override
  String get uploadDocument => 'Upload the receipt photo';

  @override
  String get documentAttached => 'Receipt attached';

  @override
  String get submitApplication => 'Submit for review';

  @override
  String get registrationSuccessful => 'Registration Successful!';

  @override
  String get underReview =>
      'Your application is under review. You can use the app now, but you cannot take clients until it is approved.';

  @override
  String get goToDashboard => 'Go to Dashboard';

  @override
  String get pendingBadge => 'Application under review';

  @override
  String get skip => 'Skip';

  @override
  String get alreadyHaveAccount => 'Already have an account?';

  @override
  String get login => 'Login';

  @override
  String get coachHeroLine1 => 'BECOME A';

  @override
  String get coachHeroLine2 => 'COACH';

  @override
  String get coachBenefit1Title => 'Create Custom Programs';

  @override
  String get coachBenefit1Body => 'Design workout plans for your clients';

  @override
  String get coachBenefit2Title => 'Manage Your Clients';

  @override
  String get coachBenefit2Body => 'Track progress and performance';

  @override
  String get coachBenefit3Title => 'Grow Your Community';

  @override
  String get coachBenefit3Body => 'Reach more people and grow your brand';

  @override
  String get personalInformation => 'Personal Information';

  @override
  String get tellUsAboutYourself => 'Tell us about yourself';

  @override
  String get professionalInformation => 'Professional Information';

  @override
  String get tellUsWhatYouCoach => 'What do you coach?';

  @override
  String get emailAddress => 'Email Address';

  @override
  String get dateOfBirth => 'Date of Birth';

  @override
  String get country => 'Country';

  @override
  String get chooseCountry => 'Choose your country';

  @override
  String get nextStep => 'Next Step';

  @override
  String get successLine1 => 'Registration';

  @override
  String get successLine2 => 'Successful!';

  @override
  String get demoNothingSaved => 'Demo mode: nothing was saved.';

  @override
  String get notSaved => 'Not saved';

  @override
  String get confirmAction => 'Confirm';

  @override
  String get searchCountries => 'Search for a country';

  @override
  String get incompleteApplication => 'Some required details are missing.';

  @override
  String get saveFailed => 'Could not save your application.';

  @override
  String get uploadingDocument => 'Uploading...';

  @override
  String get receiptReady => 'Ready to send with your application';

  @override
  String get change => 'Change';

  @override
  String get continueLabel => 'Continue';

  @override
  String get orWord => 'or';

  @override
  String get createYourAccount => 'Create Your Account';

  @override
  String get joinCommunity =>
      'Join the fitness community and start training today.';

  @override
  String get orContinueWith => 'or continue with';

  @override
  String get checkoutPayByReceipt => 'Pay by transfer and send the receipt';

  @override
  String get checkoutTitle => 'CHECKOUT';

  @override
  String get whatYouAreBuying => 'WHAT YOU ARE BUYING';

  @override
  String get paymentMethod => 'PAYMENT METHOD';

  @override
  String get cardNotConnected => 'Card payment is not connected yet';

  @override
  String get fromQuestionnaire => 'FROM THE QUESTIONNAIRE';

  @override
  String get injuriesMedical => 'INJURIES / MEDICAL';

  @override
  String get currentProgram => 'CURRENT PROGRAM';

  @override
  String get noProgramYet => 'No program assigned yet.';

  @override
  String get lastSession => 'LAST SESSION';

  @override
  String get assignProgram => 'Assign a program';

  @override
  String get myClients => 'MY CLIENTS';

  @override
  String get thisWeek => 'Commitment this week';

  @override
  String get years => 'Years';

  @override
  String get clients => 'Clients';

  @override
  String get about => 'About';

  @override
  String get plans => 'Plans';

  @override
  String get coachesTitle => 'COACHES';

  @override
  String get creditsTitle => 'Credits & Licences';

  @override
  String get exerciseData => 'Exercise data';

  @override
  String get noThirdPartyData => 'No third-party exercise data is bundled yet.';

  @override
  String get mediaTitle => 'Media';

  @override
  String get openSource => 'Open source';

  @override
  String get openSourceBody =>
      'Flutter and the packages listed in pubspec.yaml, under their own licences.';

  @override
  String get formCheckTitle => 'FORM CHECK';

  @override
  String get exerciseWord => 'Exercise';

  @override
  String get formCheckExerciseHint => 'Barbell bench press';

  @override
  String get welcomeBack => 'Welcome back,';

  @override
  String get messageWord => 'Message';

  @override
  String get startWord => 'Start';

  @override
  String get membershipsTitle => 'MEMBERSHIPS';

  @override
  String get chooseTier => 'Choose a tier';

  @override
  String get currentMembership => 'CURRENT MEMBERSHIP';

  @override
  String get daysQuestion => 'How many days per week can you work out?';

  @override
  String get goalTitle => 'Your Fitness Goal';

  @override
  String get goalSubtitle => 'Select the goal you want to reach.';

  @override
  String get egWeight => 'e.g. 70';

  @override
  String get egHeight => 'e.g. 175';

  @override
  String get egAge => 'e.g. 25';

  @override
  String get injuriesTitle => 'Any Injuries or Preferred Time?';

  @override
  String get injuriesSubtitle => 'Let us know if you have any.';

  @override
  String get injuryLabel => 'Any injury or medical condition?';

  @override
  String get preferredTime => 'Preferred workout time';

  @override
  String get optional => 'Optional';

  @override
  String get pickYour => 'PICK YOUR';

  @override
  String get coachWord => 'COACH';

  @override
  String get whereWorkout => 'Where do you work out?';

  @override
  String get atGym => 'At the Gym';

  @override
  String get atHome => 'At Home';

  @override
  String get yourPlanTitle => 'YOUR PLAN';

  @override
  String get nextUp => 'Next up';

  @override
  String get targetsTitle => 'TARGETS';

  @override
  String get whySuggested => 'WHY THE APP SUGGESTED THIS';

  @override
  String get currentTargetTitle => 'THE TARGET HE IS ON';

  @override
  String get pickExercises => 'Pick exercises';

  @override
  String get searchCatalogue => 'Search the catalogue';

  @override
  String get nothingMatches => 'Nothing matches those filters.';

  @override
  String get targetMuscle => 'TARGET';

  @override
  String get alsoWorked => 'ALSO WORKED';

  @override
  String get assignToClient => 'Assign to client';

  @override
  String get demoProgramNotSaved =>
      'Demo mode: this program was not saved or sent.';

  @override
  String get pushDayTitle => 'PUSH DAY';

  @override
  String get startWorkout => 'Start workout';

  @override
  String get demoSessionNotSaved => 'Demo mode: this session was not saved.';

  @override
  String get finishWorkout => 'Finish workout';

  @override
  String get kgUnit => 'kg';

  @override
  String get weightHint => 'weight';

  @override
  String get newWorkout => 'New workout';

  @override
  String get workoutNameHint => 'Workout name';

  @override
  String get noExercisesYet => 'No exercises yet. Add the first one.';

  @override
  String get addExercises => 'Add exercises';

  @override
  String get workoutPlanTitle => 'WORKOUT PLAN';

  @override
  String get pushDayTwoLines => 'PUSH\nDAY';

  @override
  String get focusWord => 'FOCUS';

  @override
  String get focusChestShouldersTriceps => 'CHEST, SHOULDERS\nTRICEPS';

  @override
  String get viewPlan => 'VIEW PLAN';

  @override
  String get caloriesBurned => 'CALORIES BURNED';

  @override
  String get kcalUnit => 'kcal';

  @override
  String get assignToClientSheet => 'Assign to a client';

  @override
  String get clientWord => 'Client';

  @override
  String get startDate => 'Start date';

  @override
  String get noteToClient => 'Note to the client (optional)';

  @override
  String get noteToClientHint => 'Anything he should know before day one';

  @override
  String get sendProgram => 'Send program';

  @override
  String get loadingMuscleMap => 'Loading muscle map';

  @override
  String get pickWorkout => 'Pick a workout';

  @override
  String get restDay => 'Rest day';

  @override
  String withCoach(String name) {
    return 'With $name';
  }

  @override
  String renewsOn(String date) {
    return 'Renews $date';
  }

  @override
  String coachLine(String name) {
    return 'Coach: $name';
  }

  @override
  String weekOfProgram(int week, Object total) {
    return 'Week $week of $total';
  }

  @override
  String weekShort(int week, Object total) {
    return 'Week $week/$total';
  }

  @override
  String sentToCoach(String exercise) {
    return 'Sent to your coach: $exercise';
  }

  @override
  String kcalValue(String value) {
    return '$value kcal';
  }

  @override
  String pickedCount(int count) {
    return '$count picked';
  }

  @override
  String addToWorkout(int count) {
    return 'Add $count to workout';
  }

  @override
  String get catalogueError => 'Could not load the catalogue.';

  @override
  String get workoutsError => 'Could not load your workouts.';

  @override
  String weekNumber(int n) {
    return 'Week $n';
  }

  @override
  String get programSaveFailed => 'Could not save the program:';

  @override
  String setByCoach(String name) {
    return 'Set by coach $name';
  }

  @override
  String setsCount(int done, int total) {
    return '$done/$total sets';
  }

  @override
  String get setSaveFailed => 'Could not save set';

  @override
  String get saveThatFailed => 'Could not save that:';

  @override
  String setNumber(int number) {
    return 'Set $number';
  }

  @override
  String exerciseCount(int count) {
    return '$count exercises';
  }

  @override
  String get nextCaps => 'NEXT';

  @override
  String get confirmMembershipTitle => 'CONFIRM MEMBERSHIP';

  @override
  String get amountLabel => 'AMOUNT';

  @override
  String get periodLabel => 'PERIOD';

  @override
  String get periodMonthly => 'Every month';

  @override
  String periodMonths(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n months',
      one: 'month',
    );
    return '$_temp0';
  }

  @override
  String get whatHappensNext => 'WHAT HAPPENS NEXT';

  @override
  String get nextStepTransfer =>
      'Transfer the amount to your coach, then keep the receipt.';

  @override
  String get nextStepUpload => 'Upload a picture of the receipt here.';

  @override
  String get nextStepReview =>
      'An admin reviews it. The membership becomes active after approval.';

  @override
  String get receiptSectionTitle => 'THE RECEIPT';

  @override
  String get uploadReceiptLabel => 'Upload the receipt picture';

  @override
  String get readingReceipt => 'Reading the picture...';

  @override
  String get receiptAttached => 'Receipt attached';

  @override
  String get receiptReadyToSend => 'Ready to send for review';

  @override
  String get changeReceipt => 'Replace';

  @override
  String get sendForReview => 'Send for review';

  @override
  String get sendingRequest => 'Sending...';

  @override
  String get receiptRequired => 'Pick the receipt picture first.';

  @override
  String get submitFailed => 'Could not send the request.';

  @override
  String get waitingTitle => 'WAITING FOR REVIEW';

  @override
  String get waitingBody =>
      'Your receipt is with the admin. The membership becomes active once it is approved.';

  @override
  String get demoReceiptNote =>
      'Demo: nothing was uploaded and nothing was saved.';

  @override
  String get pendingMembership => 'PENDING REVIEW';

  @override
  String get pendingBody => 'Waiting for the admin to review your receipt.';

  @override
  String choosePlan(String name) {
    return 'Choose $name';
  }

  @override
  String get yourCurrentTier => 'Your current tier';

  @override
  String noTiersCoach(String name) {
    return '$name has not published a tier yet.';
  }

  @override
  String get noTiersYet =>
      'No tiers yet. Memberships come from your coach, so this fills in once you have one.';

  @override
  String get perMonthShort => ' / mo';

  @override
  String get perMonthLong => ' / month';

  @override
  String perMonthsShort(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n months',
      one: 'month',
    );
    return '$_temp0';
  }

  @override
  String perMonths(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n months',
      one: 'month',
    );
    return '$_temp0';
  }

  @override
  String get savingWorkout => 'Saving...';

  @override
  String get saveWorkout => 'Save workout';

  @override
  String get setupNeededTitle => 'Setup not finished';

  @override
  String get setupNeededBody =>
      'The app needs the database migrations run on the server before this screen can show real data. Run them, then open the app again.';

  @override
  String get setupNeededSchema => 'The database is missing its migrations';

  @override
  String get photoFailed => 'The photo did not upload. Try again.';

  @override
  String get profileNoName => 'Your profile';

  @override
  String get savingPhoto => 'Uploading';

  @override
  String get photoNeedsConnection => 'Connect the app to add a photo.';

  @override
  String get profileRoleCoach => 'Coach';

  @override
  String get profileRoleClient => 'Client';

  @override
  String get accountDetails => 'ACCOUNT DETAILS';

  @override
  String get profileName => 'Name';

  @override
  String get profilePhone => 'Phone';

  @override
  String get coachingDetails => 'COACHING DETAILS';

  @override
  String get profileYears => 'Experience';

  @override
  String profileYearsValue(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n years',
      one: 'year',
    );
    return '$_temp0';
  }

  @override
  String get profileSpecialities => 'Specialities';

  @override
  String get profilePlanPrice => 'Plan price';

  @override
  String get profileVerification => 'ID';

  @override
  String get profileOnFile => 'On file';

  @override
  String get profileYourCoach => 'YOUR COACH';

  @override
  String get profileYourPlan => 'YOUR PLAN';

  @override
  String get profileNoCoach => 'No coach yet';

  @override
  String get profileNoPlan => 'No plan yet';

  @override
  String get profilePreferences => 'PREFERENCES';

  @override
  String get profileMore => 'MORE';

  @override
  String get loadErrorTitle => 'Could not reach the server';

  @override
  String get loadErrorBody =>
      'Check your connection and try again. Nothing was lost.';

  @override
  String get specialtyStrength => 'Strength';

  @override
  String get specialtyCardio => 'Cardio';

  @override
  String get specialtyYoga => 'Yoga';

  @override
  String get specialtyBoxing => 'Boxing';

  @override
  String get specialtyNutrition => 'Nutrition';

  @override
  String get specialtyRehab => 'Rehab';

  @override
  String get loadSlowTitle => 'The server is taking a while';

  @override
  String get loadSlowBody =>
      'The request took longer than expected. Try again in a moment. Nothing was lost.';

  @override
  String get loadServerTitle => 'Something went wrong on our side';

  @override
  String get loadServerBody =>
      'The server returned an error. Try again shortly. Nothing was lost.';

  @override
  String get retry => 'Try again';

  @override
  String get notificationsEmptyTitle => 'No notifications yet';

  @override
  String get chatEmptyTitle => 'No messages yet';

  @override
  String planCoachLine(String name) {
    return 'Coach: $name';
  }

  @override
  String get profileTitle => 'Profile';

  @override
  String get signOut => 'Sign out';

  @override
  String get languageStoredOnDevice =>
      'Stored on this device. It stays after you close the app.';

  @override
  String get enterYourName => 'Enter your name.';

  @override
  String get enterValidEmail => 'Enter a valid email address.';

  @override
  String get passwordTooShort => 'The password needs at least 8 characters.';

  @override
  String get passwordsDoNotMatch => 'The two passwords do not match.';

  @override
  String get confirmYourEmail =>
      'Check your email and confirm the address, then sign in.';

  @override
  String get emailAlreadyUsed =>
      'This email already has an account. Sign in instead.';

  @override
  String get passwordRejected =>
      'The server refused that password. Try a stronger one.';

  @override
  String get signUpFailed => 'Could not create the account.';

  @override
  String get signUpNoBackend =>
      'This build is not connected to the server, so no account was created.';

  @override
  String get signUpRateLimited =>
      'Too many confirmation emails in a short time. Wait an hour and try again.';

  @override
  String get signUpEmailRejected =>
      'The server rejected that email address. Try another one.';

  @override
  String get signUpNoConnection =>
      'We could not reach the server. Check the connection and try again.';

  @override
  String get changeTheEmail => 'Change the email';

  @override
  String get accountCreatedAnswersPending =>
      'Your account is created, but the answers did not save. Press again to finish.';

  @override
  String get noReviewsYet => 'No reviews yet';

  @override
  String get creatingAccount => 'Creating...';

  @override
  String get nextWord => 'Next';

  @override
  String get passwordWord => 'Password';

  @override
  String get confirmPassword => 'Confirm Password';

  @override
  String get fullNameLabel => 'Full Name';

  @override
  String get tabNotBuiltYet => 'This part is not built yet.';

  @override
  String get enterWeight => 'Enter your weight in kg.';

  @override
  String get enterHeight => 'Enter your height in cm.';

  @override
  String get enterAge => 'Enter your age.';

  @override
  String get weightKgLabel => 'Weight (kg)';

  @override
  String get heightCmLabel => 'Height (cm)';

  @override
  String get ageLabel => 'Age';

  @override
  String get chooseDays => 'Choose how many days.';

  @override
  String get days12 => '1-2\nDays';

  @override
  String get days34 => '3-4\nDays';

  @override
  String get days56 => '5-6\nDays';

  @override
  String get days7 => '7\nDays';

  @override
  String get finishWord => 'Finish';

  @override
  String get progressTitle => 'PROGRESS';

  @override
  String get progressFailed => 'Could not read your log.';

  @override
  String get progressSessions => 'Sessions';

  @override
  String get progressSets => 'Sets';

  @override
  String exercisesCountLabel(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'exercises',
      one: 'exercise',
    );
    return '$_temp0';
  }

  @override
  String setsCountLabel(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'sets',
      one: 'set',
    );
    return '$_temp0';
  }

  @override
  String get progressVolume => 'Volume';

  @override
  String get progressThisWeek => 'THIS WEEK';

  @override
  String get progressRecent => 'Recent sessions';

  @override
  String get progressEmpty =>
      'Nothing logged yet. Your sets appear here as soon as you finish one.';

  @override
  String get weekdaySun => 'Sun';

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
  String get chatTitle => 'CHAT';

  @override
  String get chatEmpty => 'No messages yet. Say hello to your coach.';

  @override
  String get chatHint => 'Write a message';

  @override
  String get chatSend => 'Send';

  @override
  String get chatFailed => 'Could not send.';

  @override
  String get chatLoadFailed => 'Could not read the conversation.';

  @override
  String setsOnly(int count) {
    return '$count sets';
  }

  @override
  String get chatNotLive => 'Not live. It reads when you open it.';

  @override
  String get chatYou => 'You';

  @override
  String chatLastMessage(String time) {
    return 'Last message $time';
  }

  @override
  String chatLoadedAt(String time) {
    return 'Last read at $time';
  }

  @override
  String get chatTyping => 'Typing...';

  @override
  String chatQueued(int count) {
    return '$count not sent yet';
  }

  @override
  String get chatAttachPhoto => 'Attach a photo';

  @override
  String get attachPhoto => 'Photo';

  @override
  String get attachVideo => 'Video';

  @override
  String get chatAttachmentFailed => 'The photo did not send.';

  @override
  String get chatImageUnavailable => 'The photo could not be loaded';

  @override
  String get chatPlayVideo => 'Play the clip';

  @override
  String get chatVideoUnavailable => 'The clip is not showing';

  @override
  String get catalogueReadFailed => 'The catalogue did not load.';

  @override
  String get catalogueLoading => 'Reading the catalogue...';

  @override
  String get injuryLabelShort => 'Injury or condition';

  @override
  String get demoCoachHeadline => 'Strength coach';

  @override
  String demoClientsCount(String count) {
    return '${count}k clients';
  }

  @override
  String get planMonthly => 'Monthly';

  @override
  String get planThreeMonths => '3 Months';

  @override
  String demoSubscribePrice(String price) {
    return 'Subscribe · $price/month';
  }

  @override
  String get bpBack => 'Back';

  @override
  String get bpChest => 'Chest';

  @override
  String get bpUpperLegs => 'Upper legs';

  @override
  String get bpLowerLegs => 'Lower legs';

  @override
  String get bpWaist => 'Waist';

  @override
  String get bpArms => 'Arms';

  @override
  String get bpShoulders => 'Shoulders';

  @override
  String get bpCore => 'Core';

  @override
  String get bpFullBody => 'Full body';

  @override
  String get bpNeck => 'Neck';

  @override
  String get eqBarbell => 'Barbell';

  @override
  String get eqDumbbell => 'Dumbbell';

  @override
  String get eqBodyWeight => 'Body weight';

  @override
  String get eqLeverageMachine => 'Leverage machine';

  @override
  String get eqSledMachine => 'Sled machine';

  @override
  String get eqCable => 'Cable';

  @override
  String get eqMachine => 'Machine';

  @override
  String get eqBands => 'Bands';

  @override
  String get eqKettlebell => 'Kettlebell';

  @override
  String get eqSmithMachine => 'Smith machine';

  @override
  String get eqStabilityBall => 'Stability ball';

  @override
  String get eqEzBarbell => 'EZ barbell';

  @override
  String get accountTypeTrain => 'I want to\ntrain';

  @override
  String get accountTypeCoach => 'I am a\ncoach';

  @override
  String get welcomeBackTitle => 'Welcome back';

  @override
  String get signInSubtitle =>
      'Sign in to your account and pick up where you left off.';

  @override
  String get signingIn => 'Signing in...';

  @override
  String get enterPassword => 'Enter your password.';

  @override
  String get signInFailed => 'Could not sign in.';

  @override
  String get registerAsClient => 'Create an account';

  @override
  String get goToSignIn => 'I already have an account';

  @override
  String get registerTab => 'Create account';

  @override
  String get signInTab => 'Sign in';

  @override
  String get slideOneTitleAccent => 'COACH';

  @override
  String get demoCoach1Name => 'Ahmed Khaled';

  @override
  String get demoCoach2Name => 'Omar Hassan';

  @override
  String get demoCoach3Name => 'Karim Adel';

  @override
  String get roleStrength => 'Strength Coach';

  @override
  String get roleFatLoss => 'Fat Loss Specialist';

  @override
  String get roleCalisthenics => 'Calisthenics Coach';

  @override
  String get filterAll => 'All';

  @override
  String get filterStrength => 'Strength';

  @override
  String get filterFatLoss => 'Fat Loss';

  @override
  String get filterCalisthenics => 'Calisthenics';

  @override
  String get view => 'View';

  @override
  String get subscribedBadge => 'Subscribed';

  @override
  String get coachFallbackName => 'Coach';

  @override
  String get statYearsUnit => 'yrs';

  @override
  String get plansEmpty =>
      'This coach has not put a membership up for sale yet. Ask him, or pick another coach.';

  @override
  String get plansFailed =>
      'The memberships could not be loaded. Check your connection and try again.';

  @override
  String get membershipsBannerTitle => 'Your membership is with your coach';

  @override
  String get membershipsBannerBody =>
      'He sets the tiers and the prices. A transfer receipt is reviewed before it counts.';

  @override
  String get nextPaymentLabel => 'NEXT PAYMENT';

  @override
  String get statusLabel => 'STATUS';

  @override
  String get manageMembership => 'MANAGE MEMBERSHIP';

  @override
  String get talkToCoach => 'MESSAGE YOUR COACH';

  @override
  String get statYearsCaption => 'years';

  @override
  String get statSessionsWeekCaption => 'sessions/week';

  @override
  String get statClientsUnit => 'clients';

  @override
  String get bestValue => 'BEST VALUE';

  @override
  String get demoCoachBio =>
      'Build muscle, burn fat and reach your fitness goals with personalized plans and expert guidance.';

  @override
  String pricePerMonth(String price) {
    return '$price / month';
  }

  @override
  String get onboardingTitleTwoA => 'RUN TOWARDS A';

  @override
  String get onboardingTitleTwoB => 'HEALTHIER';

  @override
  String get onboardingTitleTwoC => 'YOU';

  @override
  String get onboardingTitleThreeA => 'EVERY REP';

  @override
  String get onboardingTitleThreeB => 'COUNTS';

  @override
  String get onboardingTitleOne => 'PICK YOUR';

  @override
  String get onboardingBodyOne => 'Real coaches, real plans,\nreal progress';

  @override
  String get onboardingBodyTwo => 'Every run, every set, tracked as you go.';

  @override
  String get onboardingBodyThree => 'Photos, videos and numbers,\nin one place';

  @override
  String get onboardingFinish => 'GET STARTED';

  @override
  String get formCheckRecord => 'Record now';

  @override
  String get formCheckPickClip => 'Pick a clip';

  @override
  String get formCheckChangeClip => 'Change clip';

  @override
  String get formCheckSend => 'Send to coach';

  @override
  String get formCheckSending => 'Sending...';

  @override
  String get formCheckRetry => 'Try again';

  @override
  String get formCheckNoteLabel => 'Note for your coach (optional)';

  @override
  String get formCheckNoteHint => 'What should he look at?';

  @override
  String get formCheckHelper =>
      'Record the set or pick a clip you already filmed. Your coach checks the form and replies in chat.';

  @override
  String get formCheckReady => 'Ready to send';

  @override
  String get formCheckUploadSlow =>
      'The clip took too long to upload. Try again on a better connection, or send a shorter clip.';

  @override
  String get formCheckPreviewFailed =>
      'This clip cannot be played on this phone. You can still send it to your coach.';

  @override
  String get formCheckTooBig =>
      'That clip is larger than 10 MB. Record it from the app, or pick a shorter clip.';

  @override
  String get formCheckCameraDenied =>
      'Allow the camera for this app from the phone settings, then try again.';

  @override
  String get formCheckMissingBucket =>
      'The clips storage is not set up on this project yet. Ask the club to finish the setup, then try again.';

  @override
  String get formCheckNoCoach =>
      'No coach is linked to your account yet, so there is nobody to send this to.';

  @override
  String get formCheckDemo => 'Demo mode: nothing was sent.';

  @override
  String get formCheckFailed => 'Not sent:';

  @override
  String get formCheckClipsTitle => 'Form check clips';

  @override
  String get formCheckNoClips => 'He has not sent a clip yet.';

  @override
  String get formCheckNoBackend =>
      'Clips appear here once the app is connected.';

  @override
  String get formCheckFileGone => 'The file is no longer in storage.';

  @override
  String get formCheckWatched => 'watched';

  @override
  String get formCheckUnwatched => 'not watched yet';

  @override
  String get closeWord => 'Close';

  @override
  String get accountTypeTitle => 'Choose Account Type';

  @override
  String get accountTypeHint => 'You can change this later from your profile.';

  @override
  String get notifAnnouncementTitle => 'A message from the FIT CLUB team';

  @override
  String get notifApplicationApprovedTitle =>
      'Your coach application was approved';

  @override
  String get notifApplicationApprovedBody =>
      'You are a coach now. Your clients will show up in your list.';

  @override
  String get notifApplicationRejectedTitle =>
      'Your coach application was refused';

  @override
  String get notifApplicationRejectedBody =>
      'You can apply again with the documents it asks for.';

  @override
  String get notifSubscriptionApprovedTitle => 'Your subscription is active';

  @override
  String get notifSubscriptionApprovedBody =>
      'Your plan is on your account now.';

  @override
  String get notifSubscriptionRejectedTitle => 'Your receipt was refused';

  @override
  String get notifSubscriptionRejectedBody =>
      'Send a clear photo of the receipt and try again.';

  @override
  String get notificationsTitle => 'Notifications';

  @override
  String get notificationsEmpty =>
      'Nothing yet. Decisions on your application and your subscription land here.';

  @override
  String get notificationsMarkAllRead => 'Mark all read';

  @override
  String get notificationsUnread => 'unread';

  @override
  String get notificationsNoBackend =>
      'Notifications appear here once the app is connected.';

  @override
  String get newHere => 'New here?';

  @override
  String get todayWord => 'Today';

  @override
  String get yesterdayWord => 'Yesterday';

  @override
  String get month1 => 'Jan';

  @override
  String get month2 => 'Feb';

  @override
  String get month3 => 'Mar';

  @override
  String get month4 => 'Apr';

  @override
  String get month5 => 'May';

  @override
  String get month6 => 'Jun';

  @override
  String get month7 => 'Jul';

  @override
  String get month8 => 'Aug';

  @override
  String get month9 => 'Sep';

  @override
  String get month10 => 'Oct';

  @override
  String get month11 => 'Nov';

  @override
  String get month12 => 'Dec';

  @override
  String get homeTodayWorkout => 'Today\'s workout';

  @override
  String get homeWeeklyProgress => 'Your weekly progress';

  @override
  String get homeCaloriesBurned => 'Calories burned';

  @override
  String get homeStreak => 'Streak';

  @override
  String homeKcalValue(int kcal) {
    return '$kcal kcal';
  }

  @override
  String homeDaysValue(int days) {
    return '$days days';
  }

  @override
  String homeFactLine(int minutes, int exercises) {
    return '$minutes min • $exercises exercises';
  }

  @override
  String get homeNoCoachYet => 'No coach yet';

  @override
  String get homeFindCoach => 'Find a coach to get a plan';

  @override
  String get homeNothingToday => 'Nothing scheduled today';

  @override
  String get homeSessionToCome => 'Session details to come';

  @override
  String get homeRestDay => 'Rest day';

  @override
  String get homeNotTracked => 'not tracked';

  @override
  String homeMinutesOnly(int minutes) {
    return '$minutes min';
  }

  @override
  String homeExercisesOnly(int exercises) {
    return '$exercises exercises';
  }

  @override
  String get demoPushDay => 'Push Day';

  @override
  String get goalLoseWeight => 'Lose Weight';

  @override
  String get goalBuildMuscle => 'Build Muscle';

  @override
  String get goalGetFit => 'Get Fit';

  @override
  String get goalStayHealthy => 'Stay Healthy';

  @override
  String get planBasicDescription => 'The program and the log, on your own.';

  @override
  String get planBasicFeatureOne => 'A training program from your coach';

  @override
  String get planBasicFeatureTwo => 'Exercise library and logs';

  @override
  String get planProDescription => 'Program plus a monthly review.';

  @override
  String get planProFeatureOne => 'Everything in Basic';

  @override
  String get planProFeatureTwo => 'Monthly check-in with your coach';

  @override
  String get planProFeatureThree => 'Meal photo review';

  @override
  String get planEliteDescription => 'Direct access, adjusted every week.';

  @override
  String get planEliteFeatureOne => 'Everything in Pro';

  @override
  String get planEliteFeatureTwo => 'Weekly plan adjustments';

  @override
  String get planEliteFeatureThree => 'Direct chat with your coach';

  @override
  String get checkoutPrice => 'Price';

  @override
  String get checkoutBilled => 'Billed';

  @override
  String get checkoutPerMonth => '/ month';

  @override
  String checkoutPerMonths(int months) {
    return '/ $months months';
  }

  @override
  String get checkoutMonthly => 'Monthly';

  @override
  String checkoutEveryMonths(int months) {
    return 'Every $months months';
  }

  @override
  String get checkoutSessions => 'Sessions';

  @override
  String checkoutSessionsAMonth(int count) {
    return '$count a month';
  }

  @override
  String get checkoutParked =>
      'No payment provider is connected to the app yet. Nothing is charged and no card details are collected here; the way to pay today is a transfer, with the receipt sent to your coach.';

  @override
  String get pickerBodyPart => 'Body part';

  @override
  String get pickerEquipment => 'Equipment';

  @override
  String get muscleFront => 'Front';

  @override
  String get muscleBack => 'Back';

  @override
  String get musclePrimary => 'Primary';

  @override
  String get muscleSecondary => 'Secondary';

  @override
  String get targetsWeight => 'Weight';

  @override
  String get targetsGoal => 'Goal';

  @override
  String get targetsTrainingDays => 'Training days';

  @override
  String get targetsSuggestion => 'THE SUGGESTION';

  @override
  String get targetsChanged => 'YOUR NUMBERS (CHANGED)';

  @override
  String get targetsCalories => 'Calories';

  @override
  String get targetsCarbs => 'Carbs (g)';

  @override
  String get targetsFat => 'Fat (g)';

  @override
  String get targetsApprove => 'Approve these targets';

  @override
  String targetsDaysAWeek(int days) {
    return '$days a week';
  }

  @override
  String targetsWeightKg(String kg) {
    return '$kg kg';
  }

  @override
  String get demoPullDay => 'Pull Day';

  @override
  String get demoLegsDay => 'Legs';

  @override
  String get demoRestDay => 'Rest Day';

  @override
  String get demoFullBody => 'Full Body';

  @override
  String get demoProgramTitle => 'Mahmoud - 4 week build';

  @override
  String get clientPlanEmpty =>
      'Your coach has not sent a plan yet. It will appear here as soon as he does.';

  @override
  String get creditsIntro =>
      'Exercise clips are uploaded by coaches and hosted in our own storage. No third-party exercise media is redistributed in this app.';

  @override
  String get creditsFlutter =>
      'Flutter and the packages listed in pubspec.yaml, each under its own licence.';

  @override
  String get sessionWord => 'Session';

  @override
  String get notAnswered => 'not answered';

  @override
  String get goalLoseWeightLower => 'Lose weight';

  @override
  String get goalBuildMuscleLower => 'Build muscle';

  @override
  String get goalGetInShape => 'Get in shape';

  @override
  String get goalGeneralFitness => 'General fitness';

  @override
  String get clientDetailNoAnswers =>
      'No answers yet. He has not filled the questionnaire, so there is nothing here to build a plan from.';

  @override
  String get clientDetailNothingReported => 'Nothing reported.';

  @override
  String kcalOfTarget(int kcal) {
    return 'kcal / $kcal';
  }

  @override
  String get todayWorkoutCaps => 'TODAY\'S WORKOUT';

  @override
  String setsByRepsText(int sets, String reps) {
    return '$sets SETS X $reps REPS';
  }

  @override
  String setsByReps(int sets, int reps) {
    return '$sets SETS X $reps REPS';
  }

  @override
  String get workoutSaveFailed => 'We could not save this workout. Try again.';

  @override
  String get goToLogin => 'Go to Login';

  @override
  String get verifyEmailTitle => 'Confirm your email';

  @override
  String get verifyEmailBody =>
      'We sent a six-digit code to your email address. Enter it here to finish creating your account.';

  @override
  String get codeWord => 'Six-digit code';

  @override
  String get verifyAction => 'Verify';

  @override
  String get resendCode => 'Send a new code';

  @override
  String get codeSent => 'A new code is on its way.';

  @override
  String get codeRejected => 'That code is wrong or has expired.';

  @override
  String get forgotPassword => 'Forgot your password?';

  @override
  String get forgotTitle => 'Reset your password';

  @override
  String get forgotBody =>
      'Enter the email on your account and we will send a six-digit code.';

  @override
  String get sendCode => 'Send the code';

  @override
  String get resetTitle => 'Choose a new password';

  @override
  String get newPasswordWord => 'New password';

  @override
  String get resetAction => 'Save and sign in';

  @override
  String get resetDone => 'Password updated. Opening your account.';

  @override
  String get priceLabel => 'PRICE';

  @override
  String get statusActiveLabel => 'Active';

  @override
  String get statusPendingLabel => 'Pending review';

  @override
  String get statusExpiredLabel => 'Ended';

  @override
  String get manageSheetBody =>
      'A plan change is made with your coach. Send him a message and he will review it.';

  @override
  String get workoutPlanLabel => 'WORKOUT PLAN';

  @override
  String get todaysWorkout => 'TODAY\'S WORKOUT';

  @override
  String setsReps(int sets, String reps) {
    return '$sets × $reps';
  }

  @override
  String get restDayBody =>
      'No workout is scheduled for today. Your coach will schedule your next session.';

  @override
  String get sessionEmptyBody =>
      'Your coach has not added exercises to this session yet.';

  @override
  String get openWorkout => 'Open session';

  @override
  String get homeFailed => 'We could not load your data right now.';

  @override
  String get availableLabel => 'AVAILABLE';

  @override
  String get thisWeekLabel => 'This week';

  @override
  String get nextSessionsLabel => 'Your next sessions';

  @override
  String get nothingScheduled =>
      'Your coach has not scheduled anything this week yet.';

  @override
  String get scheduledState => 'Scheduled';

  @override
  String get doneState => 'Done';

  @override
  String get focusLabel => 'FOCUS';

  @override
  String setsRepsFull(int sets, String reps) {
    return '$sets SETS × $reps REPS';
  }

  @override
  String get workoutFailed => 'We could not load this workout right now.';

  @override
  String get programmeLabel => 'PROGRAMME';

  @override
  String get programmeFailed => 'We could not load your programme right now.';

  @override
  String get programmeEmpty =>
      'Your coach has not put sessions in this week of the programme yet.';

  @override
  String restBetweenSets(int seconds) {
    return '${seconds}s rest';
  }

  @override
  String get allCoaches => 'All Coaches';

  @override
  String get coachesSearchHint => 'Search coaches';

  @override
  String get coachesEmpty => 'No coach matches that.';

  @override
  String get startSession => 'START SESSION';

  @override
  String get restLabel => 'Rest';

  @override
  String get skipRest => 'Skip rest';

  @override
  String get sessionSavedTitle => 'Session saved';

  @override
  String get sessionSavedBody => 'Every set you ticked is in your progress.';

  @override
  String get sessionStartFailed => 'We could not start this session right now.';

  @override
  String get sessionFinishFailed =>
      'We could not save the session. Your sets are safe; try again.';

  @override
  String get doneWord => 'Done';

  @override
  String get navAllScreens => 'All screens';

  @override
  String get navCredits => 'Credits';

  @override
  String get navContinueToQuestionnaire => 'Continue to the questionnaire';

  @override
  String get navFindACoach => 'Find a coach';

  @override
  String get navProgramWeek => 'Program week';

  @override
  String get navWorkoutDetail => 'Workout detail';

  @override
  String get navWorkoutBrowse => 'Workout browse';

  @override
  String get navMuscleMap => 'Muscle map';

  @override
  String get navWorkoutPlan => 'Workout plan';

  @override
  String get navSectionStart => 'Start and account';

  @override
  String get navSectionCoaches => 'Coaches and memberships';

  @override
  String get navSectionWorkouts => 'Home and workouts';

  @override
  String get navSectionPlan => 'Plan';

  @override
  String get navSectionYou => 'Meals, progress and profile';

  @override
  String get navSectionTools => 'Coach tools';

  @override
  String get navSplash => 'Splash';

  @override
  String get navOnboarding => 'Onboarding';

  @override
  String get navAccountType => 'Account type';

  @override
  String get navSignIn => 'Sign in';

  @override
  String get navRegister => 'Register';

  @override
  String get navResetPassword => 'Reset password';

  @override
  String get navVerifyEmail => 'Verify email';

  @override
  String get navJourneyIntro => 'Journey intro';

  @override
  String get navQuestionnaire => 'Questionnaire';

  @override
  String get navRegistrationSuccess => 'Registration success';

  @override
  String get navCoaches => 'Coaches';

  @override
  String get navCoachProfile => 'Coach profile';

  @override
  String get navMembershipCheckout => 'Membership checkout';

  @override
  String get navCheckoutAlternate => 'Checkout (alternate)';

  @override
  String get navMemberships => 'Memberships';

  @override
  String get navWorkoutDetailScreen => 'Workout detail';

  @override
  String get navActiveSession => 'Active session';

  @override
  String get navSessionLog => 'Session log';

  @override
  String get navWorkoutBrowseScreen => 'Workout browse';

  @override
  String get navExerciseDetail => 'Exercise detail';

  @override
  String get navMuscleMapScreen => 'Muscle map';

  @override
  String get navExercisePicker => 'Exercise picker';

  @override
  String get navPushDay => 'Push day';

  @override
  String get navWorkoutPlanScreen => 'Workout plan';

  @override
  String get navYourPlan => 'Your plan';

  @override
  String get navClientPlanScreen => 'Client plan';

  @override
  String get navProgramme => 'Programme';

  @override
  String get navProgramWeekScreen => 'Program week';

  @override
  String get navMeals => 'Meals';

  @override
  String get navMealCheckIn => 'Meal check-in';

  @override
  String get navFormCheck => 'Form check';

  @override
  String get navNotifications => 'Notifications';

  @override
  String get navCreditsScreen => 'Credits';

  @override
  String get navTargets => 'Targets';

  @override
  String get navWorkoutBuilder => 'Workout builder';

  @override
  String get membershipDetailTitle => 'Memberships';

  @override
  String get membershipChooseTier => 'Choose a tier';

  @override
  String get membershipTransferReceipt => 'Transfer receipt';

  @override
  String get membershipReceiptHint => 'A photo or a PDF of the transfer';

  @override
  String get membershipChooseFile => 'Choose';

  @override
  String get membershipUploaded => 'Uploaded';

  @override
  String get membershipSendRequest => 'Send request';

  @override
  String get membershipRequestSent => 'Request sent';

  @override
  String get membershipRequestSentBody =>
      'Request sent. The club checks the transfer and starts the plan.';

  @override
  String get navMembershipDetail => 'Membership detail';

  @override
  String get plansSessionExpired =>
      'Your session ended. Sign in again to see the memberships.';

  @override
  String get statWeekSuffix => ' / Week';

  @override
  String membershipReviews(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count reviews',
      one: '1 review',
    );
    return '$_temp0';
  }

  @override
  String get shareFailed => 'The picture could not be made. Try again.';

  @override
  String get membershipSelected => 'Selected';

  @override
  String get membershipViewDetails => 'View details';

  @override
  String get membershipSelect => 'Select';

  @override
  String get membershipContinue => 'Continue with membership';

  @override
  String get chatRefusedTitle => 'The chat is not open yet';

  @override
  String get workoutGone => 'This workout is not available any more';

  @override
  String get profileUpdate => 'Update';

  @override
  String get profileSaving => 'Saving...';

  @override
  String get profileSaved => 'Saved.';

  @override
  String get profileSaveFailed => 'Could not save. Try again.';

  @override
  String get profileSaveNetwork => 'No connection. Nothing was saved.';

  @override
  String get profileSaveInvalid =>
      'Check the name and the phone, then try again.';

  @override
  String get profileNameRequired => 'The name cannot be empty.';

  @override
  String get profilePhoneInvalid => 'Enter a phone number, or leave it empty.';

  @override
  String get homeNutritionTitle => 'Your nutrition plan';

  @override
  String get homeNutritionKcal => 'kcal today';

  @override
  String get mineTag => 'Mine';

  @override
  String get noCoachPlanTitle => 'No plan from your coach';

  @override
  String get noCoachPlanBody =>
      'Build your own: pick the exercises, set the sets, the reps and the weight, save it and start training.';

  @override
  String get buildOwnPlan => 'Build your own plan';

  @override
  String get setsWord => 'Sets';

  @override
  String get repsWord => 'Reps';

  @override
  String get setColumnWord => 'Set';

  @override
  String get previousColumnWord => 'Previous';

  @override
  String get rangeColumnWord => 'Range';

  @override
  String get kgColumnWord => 'KG';

  @override
  String get addSet => 'Add a set';

  @override
  String get addExercise => 'Add an exercise';

  @override
  String get ownPlanNameHint => 'Name your workout';

  @override
  String get ownPlanEmptyBody => 'Add the first exercise from the catalogue.';

  @override
  String get saveWord => 'Save';

  @override
  String get savePlan => 'Save plan';

  @override
  String get waterTitle => 'Water';

  @override
  String get waterCups => 'cups of water';

  @override
  String get waterGoalReached => 'goal reached';

  @override
  String get waterSaveFailed =>
      'Could not save your water. Check your connection and tap again.';

  @override
  String get allExercises => 'All exercises';

  @override
  String get seeAll => 'See all';

  @override
  String get bpUpperArms => 'Upper arms';

  @override
  String get bpLowerArms => 'Lower arms';

  @override
  String get bpCardio => 'Cardio';

  @override
  String get exerciseLibrary => 'Exercise library';

  @override
  String get searchExercisesHint => 'Search exercises...';

  @override
  String get filterFavourites => 'Favourites';

  @override
  String get favouritesEmptyBody =>
      'Nothing saved yet. Tap the star on an exercise to keep it here.';

  @override
  String get navLibrary => 'Library';

  @override
  String get pushDayNoSession => 'No session today';

  @override
  String get pushDayNoSessionBody =>
      'A rest day, or your coach has not scheduled one yet. It will show here as soon as he does.';

  @override
  String get pushDayNoExercises => 'The session is still empty';

  @override
  String get pushDayNoExercisesBody =>
      'Your coach made the session and has not put exercises in it yet. We do not show exercises that are not his.';

  @override
  String get targetsProtein => 'Protein (g)';

  @override
  String get targetsApproveNew => 'Approve a new version';

  @override
  String get targetsApproving => 'Approving...';

  @override
  String targetsNotApproved(Object reason) {
    return 'Not approved: $reason';
  }

  @override
  String targetsMacroLine(
      Object carb, Object fat, Object kcal, Object protein) {
    return '$kcal kcal · $protein g protein · $carb g carbs · $fat g fat';
  }

  @override
  String get targetsCoachSets =>
      'Your coach sets these numbers. You read them here.';

  @override
  String targetsSetBy(Object name) {
    return 'Set by $name';
  }

  @override
  String get targetsWaitingForCoach =>
      'Your coach has not set your numbers yet.';

  @override
  String get targetsNoCoach =>
      'You have no coach, so the app\'s suggestion is yours to accept.';

  @override
  String get daySunFull => 'Sunday';

  @override
  String get dayMonFull => 'Monday';

  @override
  String get dayTueFull => 'Tuesday';

  @override
  String get dayWedFull => 'Wednesday';

  @override
  String get dayThuFull => 'Thursday';

  @override
  String get dayFriFull => 'Friday';

  @override
  String get daySatFull => 'Saturday';

  @override
  String get profileTraining => 'TRAINING';

  @override
  String get profileAccount => 'ACCOUNT';

  @override
  String get profileTargets => 'Targets';

  @override
  String get profilePushDay => 'Today\'s session';

  @override
  String get profileWorkoutPlan => 'Workout plan';

  @override
  String get profileMeals => 'Meals';

  @override
  String get profileExerciseBrowse => 'Exercises by muscle';

  @override
  String get profileCredits => 'Photo credits';

  @override
  String get profileMessageCoach => 'Message your coach';

  @override
  String get profileMembership => 'Membership';

  @override
  String get profileNotifications => 'Notifications';

  @override
  String get profileDanger => 'DANGER ZONE';

  @override
  String get profileSignOutBody =>
      'You will need your password to come back in.';

  @override
  String get profileFormCheck => 'Form check';

  @override
  String get profileMyInfo => 'MY INFO';

  @override
  String get profileMyInfoRow => 'My details';

  @override
  String get profileSupport => 'SUPPORT AND LEGAL';

  @override
  String get profileSupportFaq => 'Support and questions';

  @override
  String get profileTerms => 'Terms and conditions';

  @override
  String get profilePrivacy => 'Privacy policy';

  @override
  String get profileLicenses => 'Legal licences';

  @override
  String get profileClearData => 'Clear all data';

  @override
  String get profileClearDataBody => 'This device only';

  @override
  String get legalDraftBanner => 'Draft - needs review before release';

  @override
  String get termsTitle => 'Terms and conditions';

  @override
  String get termsBody =>
      'FIT CLUB connects you with your coach. He sets the training and the numbers; the app carries them to you.\nYour membership is paid to your coach or the gym. The app records the membership, it does not take the money.\nCalories and macros are the app\'s suggestion until your coach approves them.\nTraining is your responsibility: stop if something hurts, and the app is not a substitute for a doctor.\nRefunds are agreed with your coach, not handled by the app.';

  @override
  String get privacyTitle => 'Privacy policy';

  @override
  String get privacyBody =>
      'We keep what you give us: your name, your phone, your questionnaire answers, and what you log in training and meals.\nYour data lives on the app\'s server, tied to your account. Your coach sees the part that belongs to your training.\nWe do not sell your data and we do not share it with anyone else.\nPhotos and clips you send for a form check are seen by your coach.\nYou can ask your coach or support to delete your account.';

  @override
  String get supportTitle => 'Support and questions';

  @override
  String get supportCoachRow => 'Message your coach';

  @override
  String get faqRenewQ => 'How does my membership renew?';

  @override
  String get faqRenewA =>
      'You renew from the memberships list. Payment is with your coach or the gym; the app only records the state.';

  @override
  String get faqCreditQ => 'What is a credit?';

  @override
  String get faqCreditA =>
      'A credit is a session you hold with your coach. It shows on your membership.';

  @override
  String get faqLanguageQ => 'Where do I change the language?';

  @override
  String get faqLanguageA =>
      'In My details, under preferences. The choice is kept on this device.';

  @override
  String get faqLibraryQ => 'Something looks wrong in the exercise library';

  @override
  String get faqLibraryA =>
      'Send your coach a message with the exercise\'s name and what is wrong with it.';

  @override
  String get clearDataTitle => 'Clear this device\'s data';

  @override
  String get profileDeleteAccount => 'Delete account';

  @override
  String get profileDeleteAccountBody => 'Permanent, and there is no undo';

  @override
  String get deleteAccountTitle => 'Delete your account';

  @override
  String get deleteAccountBody =>
      'Your account is deleted on the server and cannot be used to sign in again, and every device signed into it is signed out at once. Your name, number and data disappear from your coach and from every search. The email and the phone stay bound to the deleted account, so you cannot open a new one with the same address. There is no undo.';

  @override
  String get deleteAccountPassword => 'Password';

  @override
  String get deleteAccountPasswordNeeded =>
      'Type your password so we know it is you.';

  @override
  String get deleteAccountConfirm => 'Delete account';

  @override
  String get deleteAccountWrongPassword =>
      'That password is wrong. Nothing was deleted.';

  @override
  String get deleteAccountCoachClients =>
      'You still have clients on an active subscription. Ask the admin to move them to another coach, then delete your account.';

  @override
  String get deleteAccountAlready => 'This account is already deleted.';

  @override
  String get deleteAccountFailed =>
      'The account could not be deleted just now. Try again in a moment.';

  @override
  String get clearDataBody =>
      'This clears from this device: your session, so you are signed out; the language you chose; and any cached data. Nothing on the server is deleted: your workouts, meals, targets and membership stay exactly as they are.';

  @override
  String get clearDataConfirm => 'Clear this device';

  @override
  String get cancel => 'Cancel';

  @override
  String get contentNotPublished => 'This page has not been published yet.';

  @override
  String get restMinus => '−15';

  @override
  String get restPlus => '+15';

  @override
  String get restPick => 'Pick the rest length';

  @override
  String get restFinished => 'Rest is over';

  @override
  String get chatSendingClip => 'Sending clip…';

  @override
  String get chatDeleteTitle => 'Delete message';

  @override
  String get chatDeleteForMe => 'Delete for me';

  @override
  String get chatDeleteForEveryone => 'Delete for both';

  @override
  String get chatDeleted => 'This message was deleted';

  @override
  String get chatCancel => 'Cancel';

  @override
  String get addToSession => 'Add to a session';

  @override
  String get weeklyScheduleTitle => 'Weekly schedule';

  @override
  String get chatRecordVoice => 'Record a voice note';

  @override
  String get chatMicDenied =>
      'The microphone is not allowed. Allow it in the phone settings and try again.';

  @override
  String get chatVoiceFailed =>
      'The voice note was not sent. Check the connection and try again.';

  @override
  String get chatRecording => 'Recording…';

  @override
  String get chatRecordingFull => 'That is the limit, sending it…';

  @override
  String get chatVoiceNote => 'Voice note';

  @override
  String get chatVoiceUnavailable => 'This note will not play.';

  @override
  String get pasteCode => 'Paste the code';

  @override
  String get resetCodeTitle => 'Enter the code';

  @override
  String get resetCodeBody =>
      'We sent a six-digit code to your email. Type it or paste it here.';

  @override
  String get codeContinue => 'Continue';

  @override
  String get passwordRule => 'At least 8 characters';

  @override
  String get passwordsDontMatch => 'The two passwords do not match.';

  @override
  String get resetSavePassword => 'Save the password';

  @override
  String get resetChanged => 'Password changed. Sign in with the new one.';

  @override
  String get resetChangedTitle => 'Password changed';

  @override
  String get restFinishedTitle => 'Rest finished';

  @override
  String get restFinishedBody => 'Next set when you are ready.';

  @override
  String get mealCaloriesInvalid =>
      'Enter the calories as a number, or leave the box empty.';

  @override
  String get clientPlansTitle => 'Memberships';

  @override
  String get clientPlansHeading => 'Choose your plan';

  @override
  String get clientPlansSubtitle =>
      'No coach holds your account, so your membership is with the club itself. The prices below are the ones the admin set.';

  @override
  String get clientPlansEmpty =>
      'The admin has not added any plans yet. Check back later.';

  @override
  String get clientPlansSubscribe => 'Subscribe to the chosen plan';

  @override
  String get clientPlansTrialEnded =>
      'Your free trial has ended. Choose a plan to carry on.';

  @override
  String get paymentSendTo => 'Send the money to any of these';

  @override
  String get paymentSendToHint =>
      'After the transfer, upload the receipt below so the subscription is confirmed.';

  @override
  String get foodCatAll => 'All';

  @override
  String get foodCatChicken => 'Chicken';

  @override
  String get foodCatMeat => 'Meat';

  @override
  String get foodCatFish => 'Fish';

  @override
  String get foodCatEggs => 'Eggs';

  @override
  String get foodCatDairy => 'Dairy';

  @override
  String get foodCatGrains => 'Grains';

  @override
  String get foodCatVegetables => 'Vegetables';

  @override
  String get foodCatFruits => 'Fruits';

  @override
  String get foodCatNuts => 'Nuts';

  @override
  String get foodCatLegumes => 'Legumes';

  @override
  String get programsTitle => 'Programs';

  @override
  String get programsExplore => 'Explore';

  @override
  String get programsFilter => 'Filter';

  @override
  String get programsFilterClear => 'Clear filters';

  @override
  String programsFilterShow(Object count) {
    return 'Show $count results';
  }

  @override
  String get programsEmpty => 'No programs match that filter.';

  @override
  String get programsStart => 'Pick a ready-made program';

  @override
  String get programLevelBeginner => 'Beginner';

  @override
  String get programLevelIntermediate => 'Intermediate';

  @override
  String get programLevelAdvanced => 'Advanced';

  @override
  String get programKitGym => 'Gym';

  @override
  String get programKitDumbbell => 'Dumbbells';

  @override
  String get programKitNone => 'Equipment-free';

  @override
  String programRoutines(Object count) {
    return '$count routines';
  }

  @override
  String get programsLevel => 'Level';

  @override
  String get programsEquipment => 'Equipment';

  @override
  String get formCheckAnalyse => 'Analyse my form';

  @override
  String get formCheckAnalysing => 'Analysing...';

  @override
  String get formCheckAnalysisNeedsClip => 'Pick a clip first.';

  @override
  String get formCheckAnalysisFailed => 'The analysis did not run.';

  @override
  String get formCheckAnalysisTitle => 'Movement analysis';

  @override
  String get formCheckAnalysisOnPhone => 'On this phone';

  @override
  String get formCheckMistakes => 'Mistakes';

  @override
  String get formCheckGood => 'Good';

  @override
  String get formCheckWhatToFix => 'What to fix';

  @override
  String get formCheckGeneralNotes => 'General notes on the movement';

  @override
  String get formCheckNoReps =>
      'No complete repetition was counted in this clip.';

  @override
  String get formCheckNoFindings => 'Nothing here needs correcting.';

  @override
  String get formCheckAnalysisCancel => 'Stop the analysis';
}
