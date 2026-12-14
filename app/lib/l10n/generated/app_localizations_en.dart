import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'FIT CLUB';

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
  String get mealType => 'Meal type';

  @override
  String get retake => 'Retake';

  @override
  String get notes => 'Notes';

  @override
  String get notesHint => 'Post-workout lunch - 550 kcal';

  @override
  String get sendMealToCoach => 'Send Meal to Coach';

  @override
  String get addPhotoPrompt => 'Add a photo of the meal';

  @override
  String get changePhoto => 'Change photo';

  @override
  String get becomeCoachTitle => 'Become a Coach';

  @override
  String get becomeCoachBody => 'Train clients on your own terms. Build the plans, set your price, and let the app handle the rest.';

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
  String get verificationBody => 'Upload a picture of the transfer receipt for your subscription. The admin reviews it before your account is approved.';

  @override
  String get uploadDocument => 'Upload the receipt photo';

  @override
  String get documentAttached => 'Receipt attached';

  @override
  String get submitApplication => 'Submit for review';

  @override
  String get registrationSuccessful => 'Registration Successful';

  @override
  String get underReview => 'Your application is under review. You can use the app now, but you cannot take clients until it is approved.';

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
}
