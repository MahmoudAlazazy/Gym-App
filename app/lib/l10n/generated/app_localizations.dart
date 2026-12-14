import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates = <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en')
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'FIT CLUB'**
  String get appTitle;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navPlan.
  ///
  /// In en, this message translates to:
  /// **'Plan'**
  String get navPlan;

  /// No description provided for @navExercises.
  ///
  /// In en, this message translates to:
  /// **'Exercises'**
  String get navExercises;

  /// No description provided for @navProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get navProfile;

  /// No description provided for @commonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// No description provided for @commonSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get commonSave;

  /// No description provided for @commonDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get commonDone;

  /// No description provided for @commonRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get commonRetry;

  /// No description provided for @demoBadge.
  ///
  /// In en, this message translates to:
  /// **'DEMO - not saved'**
  String get demoBadge;

  /// No description provided for @demoFinishNote.
  ///
  /// In en, this message translates to:
  /// **'Demo mode: nothing was saved.'**
  String get demoFinishNote;

  /// No description provided for @exercisesTitle.
  ///
  /// In en, this message translates to:
  /// **'Exercises'**
  String get exercisesTitle;

  /// No description provided for @exercisesSearch.
  ///
  /// In en, this message translates to:
  /// **'Search exercises'**
  String get exercisesSearch;

  /// No description provided for @exercisesBodyPart.
  ///
  /// In en, this message translates to:
  /// **'Body part'**
  String get exercisesBodyPart;

  /// No description provided for @exercisesEquipment.
  ///
  /// In en, this message translates to:
  /// **'Equipment'**
  String get exercisesEquipment;

  /// No description provided for @exercisesAny.
  ///
  /// In en, this message translates to:
  /// **'Any'**
  String get exercisesAny;

  /// No description provided for @exercisesClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get exercisesClear;

  /// No description provided for @exercisesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No exercise matches that.'**
  String get exercisesEmpty;

  /// No description provided for @exercisesError.
  ///
  /// In en, this message translates to:
  /// **'Could not load the catalogue.'**
  String get exercisesError;

  /// No description provided for @exercisesShown.
  ///
  /// In en, this message translates to:
  /// **'{count} shown'**
  String exercisesShown(int count);

  /// No description provided for @musclesWorked.
  ///
  /// In en, this message translates to:
  /// **'MUSCLES WORKED'**
  String get musclesWorked;

  /// No description provided for @howToDoIt.
  ///
  /// In en, this message translates to:
  /// **'HOW TO DO IT'**
  String get howToDoIt;

  /// No description provided for @front.
  ///
  /// In en, this message translates to:
  /// **'Front'**
  String get front;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @languageArabic.
  ///
  /// In en, this message translates to:
  /// **'Arabic'**
  String get languageArabic;

  /// No description provided for @mealCheckIn.
  ///
  /// In en, this message translates to:
  /// **'MEAL CHECK-IN'**
  String get mealCheckIn;

  /// No description provided for @slotBreakfast.
  ///
  /// In en, this message translates to:
  /// **'Breakfast'**
  String get slotBreakfast;

  /// No description provided for @slotLunch.
  ///
  /// In en, this message translates to:
  /// **'Lunch'**
  String get slotLunch;

  /// No description provided for @slotDinner.
  ///
  /// In en, this message translates to:
  /// **'Dinner'**
  String get slotDinner;

  /// No description provided for @slotSnack.
  ///
  /// In en, this message translates to:
  /// **'Snack'**
  String get slotSnack;

  /// No description provided for @nothingLogged.
  ///
  /// In en, this message translates to:
  /// **'Nothing logged yet'**
  String get nothingLogged;

  /// No description provided for @addFood.
  ///
  /// In en, this message translates to:
  /// **'Add food'**
  String get addFood;

  /// No description provided for @addPhoto.
  ///
  /// In en, this message translates to:
  /// **'Add a photo'**
  String get addPhoto;

  /// No description provided for @ownNumbers.
  ///
  /// In en, this message translates to:
  /// **'your own numbers'**
  String get ownNumbers;

  /// No description provided for @noTargetYet.
  ///
  /// In en, this message translates to:
  /// **'No target set yet'**
  String get noTargetYet;

  /// No description provided for @noDemoYet.
  ///
  /// In en, this message translates to:
  /// **'No demo yet'**
  String get noDemoYet;

  /// No description provided for @coachCanUpload.
  ///
  /// In en, this message translates to:
  /// **'Your coach can upload one'**
  String get coachCanUpload;

  /// No description provided for @minimize.
  ///
  /// In en, this message translates to:
  /// **'Minimize'**
  String get minimize;

  /// No description provided for @tapToPlay.
  ///
  /// In en, this message translates to:
  /// **'tap to play'**
  String get tapToPlay;

  /// No description provided for @play.
  ///
  /// In en, this message translates to:
  /// **'play'**
  String get play;

  /// No description provided for @coachPrefix.
  ///
  /// In en, this message translates to:
  /// **'Coach:'**
  String get coachPrefix;

  /// No description provided for @mealType.
  ///
  /// In en, this message translates to:
  /// **'Meal type'**
  String get mealType;

  /// No description provided for @retake.
  ///
  /// In en, this message translates to:
  /// **'Retake'**
  String get retake;

  /// No description provided for @notes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get notes;

  /// No description provided for @notesHint.
  ///
  /// In en, this message translates to:
  /// **'Post-workout lunch - 550 kcal'**
  String get notesHint;

  /// No description provided for @sendMealToCoach.
  ///
  /// In en, this message translates to:
  /// **'Send Meal to Coach'**
  String get sendMealToCoach;

  /// No description provided for @addPhotoPrompt.
  ///
  /// In en, this message translates to:
  /// **'Add a photo of the meal'**
  String get addPhotoPrompt;

  /// No description provided for @changePhoto.
  ///
  /// In en, this message translates to:
  /// **'Change photo'**
  String get changePhoto;

  /// No description provided for @becomeCoachTitle.
  ///
  /// In en, this message translates to:
  /// **'Become a Coach'**
  String get becomeCoachTitle;

  /// No description provided for @becomeCoachBody.
  ///
  /// In en, this message translates to:
  /// **'Train clients on your own terms. Build the plans, set your price, and let the app handle the rest.'**
  String get becomeCoachBody;

  /// No description provided for @registerAsCoach.
  ///
  /// In en, this message translates to:
  /// **'Register as a Coach'**
  String get registerAsCoach;

  /// No description provided for @coachRegistration.
  ///
  /// In en, this message translates to:
  /// **'Coach Registration'**
  String get coachRegistration;

  /// No description provided for @stepPersonal.
  ///
  /// In en, this message translates to:
  /// **'Personal Info'**
  String get stepPersonal;

  /// No description provided for @stepProfessional.
  ///
  /// In en, this message translates to:
  /// **'Professional Info'**
  String get stepProfessional;

  /// No description provided for @stepVerification.
  ///
  /// In en, this message translates to:
  /// **'Verification'**
  String get stepVerification;

  /// No description provided for @fullName.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get fullName;

  /// No description provided for @phone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get phone;

  /// No description provided for @specialities.
  ///
  /// In en, this message translates to:
  /// **'Specialities'**
  String get specialities;

  /// No description provided for @yearsExperience.
  ///
  /// In en, this message translates to:
  /// **'Years of experience'**
  String get yearsExperience;

  /// No description provided for @certifications.
  ///
  /// In en, this message translates to:
  /// **'Certifications'**
  String get certifications;

  /// No description provided for @bio.
  ///
  /// In en, this message translates to:
  /// **'About you'**
  String get bio;

  /// No description provided for @bioHint.
  ///
  /// In en, this message translates to:
  /// **'How you coach, who you train'**
  String get bioHint;

  /// No description provided for @verificationTitle.
  ///
  /// In en, this message translates to:
  /// **'Payment receipt'**
  String get verificationTitle;

  /// No description provided for @verificationBody.
  ///
  /// In en, this message translates to:
  /// **'Upload a picture of the transfer receipt for your subscription. The admin reviews it before your account is approved.'**
  String get verificationBody;

  /// No description provided for @uploadDocument.
  ///
  /// In en, this message translates to:
  /// **'Upload the receipt photo'**
  String get uploadDocument;

  /// No description provided for @documentAttached.
  ///
  /// In en, this message translates to:
  /// **'Receipt attached'**
  String get documentAttached;

  /// No description provided for @submitApplication.
  ///
  /// In en, this message translates to:
  /// **'Submit for review'**
  String get submitApplication;

  /// No description provided for @registrationSuccessful.
  ///
  /// In en, this message translates to:
  /// **'Registration Successful'**
  String get registrationSuccessful;

  /// No description provided for @underReview.
  ///
  /// In en, this message translates to:
  /// **'Your application is under review. You can use the app now, but you cannot take clients until it is approved.'**
  String get underReview;

  /// No description provided for @goToDashboard.
  ///
  /// In en, this message translates to:
  /// **'Go to Dashboard'**
  String get goToDashboard;

  /// No description provided for @pendingBadge.
  ///
  /// In en, this message translates to:
  /// **'Application under review'**
  String get pendingBadge;

  /// No description provided for @skip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skip;

  /// No description provided for @alreadyHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'Already have an account?'**
  String get alreadyHaveAccount;

  /// No description provided for @login.
  ///
  /// In en, this message translates to:
  /// **'Login'**
  String get login;

  /// No description provided for @coachHeroLine1.
  ///
  /// In en, this message translates to:
  /// **'BECOME A'**
  String get coachHeroLine1;

  /// No description provided for @coachHeroLine2.
  ///
  /// In en, this message translates to:
  /// **'COACH'**
  String get coachHeroLine2;

  /// No description provided for @coachBenefit1Title.
  ///
  /// In en, this message translates to:
  /// **'Create Custom Programs'**
  String get coachBenefit1Title;

  /// No description provided for @coachBenefit1Body.
  ///
  /// In en, this message translates to:
  /// **'Design workout plans for your clients'**
  String get coachBenefit1Body;

  /// No description provided for @coachBenefit2Title.
  ///
  /// In en, this message translates to:
  /// **'Manage Your Clients'**
  String get coachBenefit2Title;

  /// No description provided for @coachBenefit2Body.
  ///
  /// In en, this message translates to:
  /// **'Track progress and performance'**
  String get coachBenefit2Body;

  /// No description provided for @coachBenefit3Title.
  ///
  /// In en, this message translates to:
  /// **'Grow Your Community'**
  String get coachBenefit3Title;

  /// No description provided for @coachBenefit3Body.
  ///
  /// In en, this message translates to:
  /// **'Reach more people and grow your brand'**
  String get coachBenefit3Body;

  /// No description provided for @personalInformation.
  ///
  /// In en, this message translates to:
  /// **'Personal Information'**
  String get personalInformation;

  /// No description provided for @tellUsAboutYourself.
  ///
  /// In en, this message translates to:
  /// **'Tell us about yourself'**
  String get tellUsAboutYourself;

  /// No description provided for @professionalInformation.
  ///
  /// In en, this message translates to:
  /// **'Professional Information'**
  String get professionalInformation;

  /// No description provided for @tellUsWhatYouCoach.
  ///
  /// In en, this message translates to:
  /// **'What do you coach?'**
  String get tellUsWhatYouCoach;

  /// No description provided for @emailAddress.
  ///
  /// In en, this message translates to:
  /// **'Email Address'**
  String get emailAddress;

  /// No description provided for @dateOfBirth.
  ///
  /// In en, this message translates to:
  /// **'Date of Birth'**
  String get dateOfBirth;

  /// No description provided for @country.
  ///
  /// In en, this message translates to:
  /// **'Country'**
  String get country;

  /// No description provided for @chooseCountry.
  ///
  /// In en, this message translates to:
  /// **'Choose your country'**
  String get chooseCountry;

  /// No description provided for @nextStep.
  ///
  /// In en, this message translates to:
  /// **'Next Step'**
  String get nextStep;

  /// No description provided for @successLine1.
  ///
  /// In en, this message translates to:
  /// **'Registration'**
  String get successLine1;

  /// No description provided for @successLine2.
  ///
  /// In en, this message translates to:
  /// **'Successful!'**
  String get successLine2;

  /// No description provided for @demoNothingSaved.
  ///
  /// In en, this message translates to:
  /// **'Demo mode: nothing was saved.'**
  String get demoNothingSaved;

  /// No description provided for @notSaved.
  ///
  /// In en, this message translates to:
  /// **'Not saved'**
  String get notSaved;

  /// No description provided for @confirmAction.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirmAction;

  /// No description provided for @searchCountries.
  ///
  /// In en, this message translates to:
  /// **'Search for a country'**
  String get searchCountries;

  /// No description provided for @incompleteApplication.
  ///
  /// In en, this message translates to:
  /// **'Some required details are missing.'**
  String get incompleteApplication;

  /// No description provided for @saveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save your application.'**
  String get saveFailed;

  /// No description provided for @uploadingDocument.
  ///
  /// In en, this message translates to:
  /// **'Uploading...'**
  String get uploadingDocument;

  /// No description provided for @receiptReady.
  ///
  /// In en, this message translates to:
  /// **'Ready to send with your application'**
  String get receiptReady;

  /// No description provided for @change.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get change;
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {


  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar': return AppLocalizationsAr();
    case 'en': return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.'
  );
}
