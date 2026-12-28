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
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    ...GlobalMaterialLocalizations.delegates,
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

  /// No description provided for @navPlans.
  ///
  /// In en, this message translates to:
  /// **'Plans'**
  String get navPlans;

  /// No description provided for @navProgress.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get navProgress;

  /// No description provided for @navChat.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get navChat;

  /// No description provided for @navClients.
  ///
  /// In en, this message translates to:
  /// **'Clients'**
  String get navClients;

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

  /// No description provided for @sessionLogEmpty.
  ///
  /// In en, this message translates to:
  /// **'There are no exercises in this session yet. Your coach has not added them.'**
  String get sessionLogEmpty;

  /// No description provided for @clientNameFallback.
  ///
  /// In en, this message translates to:
  /// **'Unnamed client'**
  String get clientNameFallback;

  /// No description provided for @macroProtein.
  ///
  /// In en, this message translates to:
  /// **'Protein'**
  String get macroProtein;

  /// No description provided for @macroCarb.
  ///
  /// In en, this message translates to:
  /// **'Carbs'**
  String get macroCarb;

  /// No description provided for @macroFat.
  ///
  /// In en, this message translates to:
  /// **'Fat'**
  String get macroFat;

  /// No description provided for @targetsWhyBody.
  ///
  /// In en, this message translates to:
  /// **'Energy = weight x (30 + 0.9 per training day), then the goal moves it (lose 20% off, get in shape 10% off, build 10% on). Protein is 2.0 g per kg when cutting and 1.8 otherwise, fat is 25% of the calories, carbohydrate is the rest.'**
  String get targetsWhyBody;

  /// No description provided for @targetsWeightFallback.
  ///
  /// In en, this message translates to:
  /// **'{kg} kg (no weight on file, so 75 kg)'**
  String targetsWeightFallback(int kg);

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

  /// No description provided for @foodSearchTitle.
  ///
  /// In en, this message translates to:
  /// **'Add from the food catalogue'**
  String get foodSearchTitle;

  /// No description provided for @foodSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search a food'**
  String get foodSearchHint;

  /// No description provided for @foodSearchPrompt.
  ///
  /// In en, this message translates to:
  /// **'Type at least two letters: the search is the club\'s own food catalogue.'**
  String get foodSearchPrompt;

  /// No description provided for @foodSearchEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing in the catalogue matches that.'**
  String get foodSearchEmpty;

  /// No description provided for @foodSearchFailed.
  ///
  /// In en, this message translates to:
  /// **'The catalogue did not answer. Try again.'**
  String get foodSearchFailed;

  /// No description provided for @foodLogFailed.
  ///
  /// In en, this message translates to:
  /// **'That could not be saved to your day. Try again.'**
  String get foodLogFailed;

  /// No description provided for @foodPer100.
  ///
  /// In en, this message translates to:
  /// **'{kcal} kcal / 100 g'**
  String foodPer100(int kcal);

  /// No description provided for @foodMacros.
  ///
  /// In en, this message translates to:
  /// **'P {protein} · C {carbs} · F {fat}'**
  String foodMacros(int protein, int carbs, int fat);

  /// No description provided for @foodGrams.
  ///
  /// In en, this message translates to:
  /// **'Grams'**
  String get foodGrams;

  /// No description provided for @foodAddToDay.
  ///
  /// In en, this message translates to:
  /// **'Add to my day'**
  String get foodAddToDay;

  /// No description provided for @foodSearchRow.
  ///
  /// In en, this message translates to:
  /// **'Add from the food catalogue'**
  String get foodSearchRow;

  /// No description provided for @foodSearchRowBody.
  ///
  /// In en, this message translates to:
  /// **'Real foods, with their calories and macros'**
  String get foodSearchRowBody;

  /// No description provided for @planMealsRow.
  ///
  /// In en, this message translates to:
  /// **'Your coach\'s meals'**
  String get planMealsRow;

  /// No description provided for @planMealsRowBody.
  ///
  /// In en, this message translates to:
  /// **'Follow the plan he sent you'**
  String get planMealsRowBody;

  /// No description provided for @membershipHeldTitle.
  ///
  /// In en, this message translates to:
  /// **'Your membership'**
  String get membershipHeldTitle;

  /// No description provided for @membershipRenewsOn.
  ///
  /// In en, this message translates to:
  /// **'Renews on'**
  String get membershipRenewsOn;

  /// No description provided for @membershipCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel membership'**
  String get membershipCancel;

  /// No description provided for @membershipCancelTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel your membership?'**
  String get membershipCancelTitle;

  /// No description provided for @membershipCancelBody.
  ///
  /// In en, this message translates to:
  /// **'It ends now, not at the end of the period you paid for: the rest of your time with this coach is gone, and he stops seeing you as a client. To come back you subscribe again with a new receipt. There is no undo.'**
  String get membershipCancelBody;

  /// No description provided for @membershipCancelConfirm.
  ///
  /// In en, this message translates to:
  /// **'Cancel it'**
  String get membershipCancelConfirm;

  /// No description provided for @membershipCancelFailed.
  ///
  /// In en, this message translates to:
  /// **'The membership could not be cancelled just now. Try again.'**
  String get membershipCancelFailed;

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

  /// No description provided for @swapFood.
  ///
  /// In en, this message translates to:
  /// **'Swap'**
  String get swapFood;

  /// No description provided for @gramsUnit.
  ///
  /// In en, this message translates to:
  /// **'g'**
  String get gramsUnit;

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

  /// No description provided for @caloriesLabel.
  ///
  /// In en, this message translates to:
  /// **'Calories'**
  String get caloriesLabel;

  /// No description provided for @caloriesHint.
  ///
  /// In en, this message translates to:
  /// **'0'**
  String get caloriesHint;

  /// No description provided for @fromCoachLibrary.
  ///
  /// In en, this message translates to:
  /// **'From your coach'**
  String get fromCoachLibrary;

  /// No description provided for @receiptSent.
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get receiptSent;

  /// No description provided for @receiptDelivered.
  ///
  /// In en, this message translates to:
  /// **'Delivered'**
  String get receiptDelivered;

  /// No description provided for @receiptRead.
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get receiptRead;

  /// No description provided for @receiptNotSent.
  ///
  /// In en, this message translates to:
  /// **'Not sent yet'**
  String get receiptNotSent;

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

  /// No description provided for @mealCheckInChat.
  ///
  /// In en, this message translates to:
  /// **'Meal check-in · {slot}\n{calories} kcal\n{note}'**
  String mealCheckInChat(Object calories, Object note, Object slot);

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
  /// **'Registration Successful!'**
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

  /// No description provided for @continueLabel.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueLabel;

  /// No description provided for @orWord.
  ///
  /// In en, this message translates to:
  /// **'or'**
  String get orWord;

  /// No description provided for @createYourAccount.
  ///
  /// In en, this message translates to:
  /// **'Create Your Account'**
  String get createYourAccount;

  /// No description provided for @joinCommunity.
  ///
  /// In en, this message translates to:
  /// **'Join the fitness community and start training today.'**
  String get joinCommunity;

  /// No description provided for @orContinueWith.
  ///
  /// In en, this message translates to:
  /// **'or continue with'**
  String get orContinueWith;

  /// No description provided for @checkoutPayByReceipt.
  ///
  /// In en, this message translates to:
  /// **'Pay by transfer and send the receipt'**
  String get checkoutPayByReceipt;

  /// No description provided for @checkoutTitle.
  ///
  /// In en, this message translates to:
  /// **'CHECKOUT'**
  String get checkoutTitle;

  /// No description provided for @whatYouAreBuying.
  ///
  /// In en, this message translates to:
  /// **'WHAT YOU ARE BUYING'**
  String get whatYouAreBuying;

  /// No description provided for @paymentMethod.
  ///
  /// In en, this message translates to:
  /// **'PAYMENT METHOD'**
  String get paymentMethod;

  /// No description provided for @cardNotConnected.
  ///
  /// In en, this message translates to:
  /// **'Card payment is not connected yet'**
  String get cardNotConnected;

  /// No description provided for @fromQuestionnaire.
  ///
  /// In en, this message translates to:
  /// **'FROM THE QUESTIONNAIRE'**
  String get fromQuestionnaire;

  /// No description provided for @injuriesMedical.
  ///
  /// In en, this message translates to:
  /// **'INJURIES / MEDICAL'**
  String get injuriesMedical;

  /// No description provided for @currentProgram.
  ///
  /// In en, this message translates to:
  /// **'CURRENT PROGRAM'**
  String get currentProgram;

  /// No description provided for @noProgramYet.
  ///
  /// In en, this message translates to:
  /// **'No program assigned yet.'**
  String get noProgramYet;

  /// No description provided for @lastSession.
  ///
  /// In en, this message translates to:
  /// **'LAST SESSION'**
  String get lastSession;

  /// No description provided for @assignProgram.
  ///
  /// In en, this message translates to:
  /// **'Assign a program'**
  String get assignProgram;

  /// No description provided for @myClients.
  ///
  /// In en, this message translates to:
  /// **'MY CLIENTS'**
  String get myClients;

  /// No description provided for @thisWeek.
  ///
  /// In en, this message translates to:
  /// **'Commitment this week'**
  String get thisWeek;

  /// No description provided for @years.
  ///
  /// In en, this message translates to:
  /// **'Years'**
  String get years;

  /// No description provided for @clients.
  ///
  /// In en, this message translates to:
  /// **'Clients'**
  String get clients;

  /// No description provided for @about.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get about;

  /// No description provided for @plans.
  ///
  /// In en, this message translates to:
  /// **'Plans'**
  String get plans;

  /// No description provided for @coachesTitle.
  ///
  /// In en, this message translates to:
  /// **'COACHES'**
  String get coachesTitle;

  /// No description provided for @creditsTitle.
  ///
  /// In en, this message translates to:
  /// **'Credits & Licences'**
  String get creditsTitle;

  /// No description provided for @exerciseData.
  ///
  /// In en, this message translates to:
  /// **'Exercise data'**
  String get exerciseData;

  /// No description provided for @noThirdPartyData.
  ///
  /// In en, this message translates to:
  /// **'No third-party exercise data is bundled yet.'**
  String get noThirdPartyData;

  /// No description provided for @mediaTitle.
  ///
  /// In en, this message translates to:
  /// **'Media'**
  String get mediaTitle;

  /// No description provided for @openSource.
  ///
  /// In en, this message translates to:
  /// **'Open source'**
  String get openSource;

  /// No description provided for @openSourceBody.
  ///
  /// In en, this message translates to:
  /// **'Flutter and the packages listed in pubspec.yaml, under their own licences.'**
  String get openSourceBody;

  /// No description provided for @formCheckTitle.
  ///
  /// In en, this message translates to:
  /// **'FORM CHECK'**
  String get formCheckTitle;

  /// No description provided for @exerciseWord.
  ///
  /// In en, this message translates to:
  /// **'Exercise'**
  String get exerciseWord;

  /// No description provided for @formCheckExerciseHint.
  ///
  /// In en, this message translates to:
  /// **'Barbell bench press'**
  String get formCheckExerciseHint;

  /// No description provided for @welcomeBack.
  ///
  /// In en, this message translates to:
  /// **'Welcome back,'**
  String get welcomeBack;

  /// No description provided for @messageWord.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get messageWord;

  /// No description provided for @startWord.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get startWord;

  /// No description provided for @membershipsTitle.
  ///
  /// In en, this message translates to:
  /// **'MEMBERSHIPS'**
  String get membershipsTitle;

  /// No description provided for @chooseTier.
  ///
  /// In en, this message translates to:
  /// **'Choose a tier'**
  String get chooseTier;

  /// No description provided for @currentMembership.
  ///
  /// In en, this message translates to:
  /// **'CURRENT MEMBERSHIP'**
  String get currentMembership;

  /// No description provided for @daysQuestion.
  ///
  /// In en, this message translates to:
  /// **'How many days per week can you work out?'**
  String get daysQuestion;

  /// No description provided for @goalTitle.
  ///
  /// In en, this message translates to:
  /// **'Your Fitness Goal'**
  String get goalTitle;

  /// No description provided for @goalSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Select the goal you want to reach.'**
  String get goalSubtitle;

  /// No description provided for @egWeight.
  ///
  /// In en, this message translates to:
  /// **'e.g. 70'**
  String get egWeight;

  /// No description provided for @egHeight.
  ///
  /// In en, this message translates to:
  /// **'e.g. 175'**
  String get egHeight;

  /// No description provided for @egAge.
  ///
  /// In en, this message translates to:
  /// **'e.g. 25'**
  String get egAge;

  /// No description provided for @injuriesTitle.
  ///
  /// In en, this message translates to:
  /// **'Any Injuries or Preferred Time?'**
  String get injuriesTitle;

  /// No description provided for @injuriesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Let us know if you have any.'**
  String get injuriesSubtitle;

  /// No description provided for @injuryLabel.
  ///
  /// In en, this message translates to:
  /// **'Any injury or medical condition?'**
  String get injuryLabel;

  /// No description provided for @preferredTime.
  ///
  /// In en, this message translates to:
  /// **'Preferred workout time'**
  String get preferredTime;

  /// No description provided for @optional.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get optional;

  /// No description provided for @pickYour.
  ///
  /// In en, this message translates to:
  /// **'PICK YOUR'**
  String get pickYour;

  /// No description provided for @coachWord.
  ///
  /// In en, this message translates to:
  /// **'COACH'**
  String get coachWord;

  /// No description provided for @whereWorkout.
  ///
  /// In en, this message translates to:
  /// **'Where do you work out?'**
  String get whereWorkout;

  /// No description provided for @atGym.
  ///
  /// In en, this message translates to:
  /// **'At the Gym'**
  String get atGym;

  /// No description provided for @atHome.
  ///
  /// In en, this message translates to:
  /// **'At Home'**
  String get atHome;

  /// No description provided for @yourPlanTitle.
  ///
  /// In en, this message translates to:
  /// **'YOUR PLAN'**
  String get yourPlanTitle;

  /// No description provided for @nextUp.
  ///
  /// In en, this message translates to:
  /// **'Next up'**
  String get nextUp;

  /// No description provided for @targetsTitle.
  ///
  /// In en, this message translates to:
  /// **'TARGETS'**
  String get targetsTitle;

  /// No description provided for @whySuggested.
  ///
  /// In en, this message translates to:
  /// **'WHY THE APP SUGGESTED THIS'**
  String get whySuggested;

  /// No description provided for @currentTargetTitle.
  ///
  /// In en, this message translates to:
  /// **'THE TARGET HE IS ON'**
  String get currentTargetTitle;

  /// No description provided for @pickExercises.
  ///
  /// In en, this message translates to:
  /// **'Pick exercises'**
  String get pickExercises;

  /// No description provided for @searchCatalogue.
  ///
  /// In en, this message translates to:
  /// **'Search the catalogue'**
  String get searchCatalogue;

  /// No description provided for @nothingMatches.
  ///
  /// In en, this message translates to:
  /// **'Nothing matches those filters.'**
  String get nothingMatches;

  /// No description provided for @targetMuscle.
  ///
  /// In en, this message translates to:
  /// **'TARGET'**
  String get targetMuscle;

  /// No description provided for @alsoWorked.
  ///
  /// In en, this message translates to:
  /// **'ALSO WORKED'**
  String get alsoWorked;

  /// No description provided for @assignToClient.
  ///
  /// In en, this message translates to:
  /// **'Assign to client'**
  String get assignToClient;

  /// No description provided for @demoProgramNotSaved.
  ///
  /// In en, this message translates to:
  /// **'Demo mode: this program was not saved or sent.'**
  String get demoProgramNotSaved;

  /// No description provided for @pushDayTitle.
  ///
  /// In en, this message translates to:
  /// **'PUSH DAY'**
  String get pushDayTitle;

  /// No description provided for @startWorkout.
  ///
  /// In en, this message translates to:
  /// **'Start workout'**
  String get startWorkout;

  /// No description provided for @demoSessionNotSaved.
  ///
  /// In en, this message translates to:
  /// **'Demo mode: this session was not saved.'**
  String get demoSessionNotSaved;

  /// No description provided for @finishWorkout.
  ///
  /// In en, this message translates to:
  /// **'Finish workout'**
  String get finishWorkout;

  /// No description provided for @kgUnit.
  ///
  /// In en, this message translates to:
  /// **'kg'**
  String get kgUnit;

  /// No description provided for @weightHint.
  ///
  /// In en, this message translates to:
  /// **'weight'**
  String get weightHint;

  /// No description provided for @newWorkout.
  ///
  /// In en, this message translates to:
  /// **'New workout'**
  String get newWorkout;

  /// No description provided for @workoutNameHint.
  ///
  /// In en, this message translates to:
  /// **'Workout name'**
  String get workoutNameHint;

  /// No description provided for @noExercisesYet.
  ///
  /// In en, this message translates to:
  /// **'No exercises yet. Add the first one.'**
  String get noExercisesYet;

  /// No description provided for @addExercises.
  ///
  /// In en, this message translates to:
  /// **'Add exercises'**
  String get addExercises;

  /// No description provided for @workoutPlanTitle.
  ///
  /// In en, this message translates to:
  /// **'WORKOUT PLAN'**
  String get workoutPlanTitle;

  /// No description provided for @pushDayTwoLines.
  ///
  /// In en, this message translates to:
  /// **'PUSH\nDAY'**
  String get pushDayTwoLines;

  /// No description provided for @focusWord.
  ///
  /// In en, this message translates to:
  /// **'FOCUS'**
  String get focusWord;

  /// No description provided for @focusChestShouldersTriceps.
  ///
  /// In en, this message translates to:
  /// **'CHEST, SHOULDERS\nTRICEPS'**
  String get focusChestShouldersTriceps;

  /// No description provided for @viewPlan.
  ///
  /// In en, this message translates to:
  /// **'VIEW PLAN'**
  String get viewPlan;

  /// No description provided for @caloriesBurned.
  ///
  /// In en, this message translates to:
  /// **'CALORIES BURNED'**
  String get caloriesBurned;

  /// No description provided for @kcalUnit.
  ///
  /// In en, this message translates to:
  /// **'kcal'**
  String get kcalUnit;

  /// No description provided for @assignToClientSheet.
  ///
  /// In en, this message translates to:
  /// **'Assign to a client'**
  String get assignToClientSheet;

  /// No description provided for @clientWord.
  ///
  /// In en, this message translates to:
  /// **'Client'**
  String get clientWord;

  /// No description provided for @startDate.
  ///
  /// In en, this message translates to:
  /// **'Start date'**
  String get startDate;

  /// No description provided for @noteToClient.
  ///
  /// In en, this message translates to:
  /// **'Note to the client (optional)'**
  String get noteToClient;

  /// No description provided for @noteToClientHint.
  ///
  /// In en, this message translates to:
  /// **'Anything he should know before day one'**
  String get noteToClientHint;

  /// No description provided for @sendProgram.
  ///
  /// In en, this message translates to:
  /// **'Send program'**
  String get sendProgram;

  /// No description provided for @loadingMuscleMap.
  ///
  /// In en, this message translates to:
  /// **'Loading muscle map'**
  String get loadingMuscleMap;

  /// No description provided for @pickWorkout.
  ///
  /// In en, this message translates to:
  /// **'Pick a workout'**
  String get pickWorkout;

  /// No description provided for @restDay.
  ///
  /// In en, this message translates to:
  /// **'Rest day'**
  String get restDay;

  /// No description provided for @withCoach.
  ///
  /// In en, this message translates to:
  /// **'With {name}'**
  String withCoach(String name);

  /// No description provided for @renewsOn.
  ///
  /// In en, this message translates to:
  /// **'Renews {date}'**
  String renewsOn(String date);

  /// No description provided for @coachLine.
  ///
  /// In en, this message translates to:
  /// **'Coach: {name}'**
  String coachLine(String name);

  /// No description provided for @weekOfProgram.
  ///
  /// In en, this message translates to:
  /// **'Week {week} of {total}'**
  String weekOfProgram(int week, Object total);

  /// No description provided for @weekShort.
  ///
  /// In en, this message translates to:
  /// **'Week {week}/{total}'**
  String weekShort(int week, Object total);

  /// No description provided for @sentToCoach.
  ///
  /// In en, this message translates to:
  /// **'Sent to your coach: {exercise}'**
  String sentToCoach(String exercise);

  /// No description provided for @kcalValue.
  ///
  /// In en, this message translates to:
  /// **'{value} kcal'**
  String kcalValue(String value);

  /// No description provided for @pickedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} picked'**
  String pickedCount(int count);

  /// No description provided for @addToWorkout.
  ///
  /// In en, this message translates to:
  /// **'Add {count} to workout'**
  String addToWorkout(int count);

  /// No description provided for @catalogueError.
  ///
  /// In en, this message translates to:
  /// **'Could not load the catalogue.'**
  String get catalogueError;

  /// No description provided for @workoutsError.
  ///
  /// In en, this message translates to:
  /// **'Could not load your workouts.'**
  String get workoutsError;

  /// No description provided for @weekNumber.
  ///
  /// In en, this message translates to:
  /// **'Week {n}'**
  String weekNumber(int n);

  /// No description provided for @programSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save the program:'**
  String get programSaveFailed;

  /// No description provided for @setByCoach.
  ///
  /// In en, this message translates to:
  /// **'Set by coach {name}'**
  String setByCoach(String name);

  /// No description provided for @setsCount.
  ///
  /// In en, this message translates to:
  /// **'{done}/{total} sets'**
  String setsCount(int done, int total);

  /// No description provided for @setSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save set'**
  String get setSaveFailed;

  /// No description provided for @saveThatFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save that:'**
  String get saveThatFailed;

  /// No description provided for @setNumber.
  ///
  /// In en, this message translates to:
  /// **'Set {number}'**
  String setNumber(int number);

  /// No description provided for @exerciseCount.
  ///
  /// In en, this message translates to:
  /// **'{count} exercises'**
  String exerciseCount(int count);

  /// No description provided for @nextCaps.
  ///
  /// In en, this message translates to:
  /// **'NEXT'**
  String get nextCaps;

  /// No description provided for @confirmMembershipTitle.
  ///
  /// In en, this message translates to:
  /// **'CONFIRM MEMBERSHIP'**
  String get confirmMembershipTitle;

  /// No description provided for @amountLabel.
  ///
  /// In en, this message translates to:
  /// **'AMOUNT'**
  String get amountLabel;

  /// No description provided for @periodLabel.
  ///
  /// In en, this message translates to:
  /// **'PERIOD'**
  String get periodLabel;

  /// No description provided for @periodMonthly.
  ///
  /// In en, this message translates to:
  /// **'Every month'**
  String get periodMonthly;

  /// No description provided for @periodMonths.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{month} other{{n} months}}'**
  String periodMonths(int n);

  /// No description provided for @whatHappensNext.
  ///
  /// In en, this message translates to:
  /// **'WHAT HAPPENS NEXT'**
  String get whatHappensNext;

  /// No description provided for @nextStepTransfer.
  ///
  /// In en, this message translates to:
  /// **'Transfer the amount to your coach, then keep the receipt.'**
  String get nextStepTransfer;

  /// No description provided for @nextStepUpload.
  ///
  /// In en, this message translates to:
  /// **'Upload a picture of the receipt here.'**
  String get nextStepUpload;

  /// No description provided for @nextStepReview.
  ///
  /// In en, this message translates to:
  /// **'An admin reviews it. The membership becomes active after approval.'**
  String get nextStepReview;

  /// No description provided for @receiptSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'THE RECEIPT'**
  String get receiptSectionTitle;

  /// No description provided for @uploadReceiptLabel.
  ///
  /// In en, this message translates to:
  /// **'Upload the receipt picture'**
  String get uploadReceiptLabel;

  /// No description provided for @readingReceipt.
  ///
  /// In en, this message translates to:
  /// **'Reading the picture...'**
  String get readingReceipt;

  /// No description provided for @receiptAttached.
  ///
  /// In en, this message translates to:
  /// **'Receipt attached'**
  String get receiptAttached;

  /// No description provided for @receiptReadyToSend.
  ///
  /// In en, this message translates to:
  /// **'Ready to send for review'**
  String get receiptReadyToSend;

  /// No description provided for @changeReceipt.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get changeReceipt;

  /// No description provided for @sendForReview.
  ///
  /// In en, this message translates to:
  /// **'Send for review'**
  String get sendForReview;

  /// No description provided for @sendingRequest.
  ///
  /// In en, this message translates to:
  /// **'Sending...'**
  String get sendingRequest;

  /// No description provided for @receiptRequired.
  ///
  /// In en, this message translates to:
  /// **'Pick the receipt picture first.'**
  String get receiptRequired;

  /// No description provided for @submitFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not send the request.'**
  String get submitFailed;

  /// No description provided for @waitingTitle.
  ///
  /// In en, this message translates to:
  /// **'WAITING FOR REVIEW'**
  String get waitingTitle;

  /// No description provided for @waitingBody.
  ///
  /// In en, this message translates to:
  /// **'Your receipt is with the admin. The membership becomes active once it is approved.'**
  String get waitingBody;

  /// No description provided for @demoReceiptNote.
  ///
  /// In en, this message translates to:
  /// **'Demo: nothing was uploaded and nothing was saved.'**
  String get demoReceiptNote;

  /// No description provided for @pendingMembership.
  ///
  /// In en, this message translates to:
  /// **'PENDING REVIEW'**
  String get pendingMembership;

  /// No description provided for @pendingBody.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the admin to review your receipt.'**
  String get pendingBody;

  /// No description provided for @choosePlan.
  ///
  /// In en, this message translates to:
  /// **'Choose {name}'**
  String choosePlan(String name);

  /// No description provided for @yourCurrentTier.
  ///
  /// In en, this message translates to:
  /// **'Your current tier'**
  String get yourCurrentTier;

  /// No description provided for @noTiersCoach.
  ///
  /// In en, this message translates to:
  /// **'{name} has not published a tier yet.'**
  String noTiersCoach(String name);

  /// No description provided for @noTiersYet.
  ///
  /// In en, this message translates to:
  /// **'No tiers yet. Memberships come from your coach, so this fills in once you have one.'**
  String get noTiersYet;

  /// No description provided for @perMonthShort.
  ///
  /// In en, this message translates to:
  /// **' / mo'**
  String get perMonthShort;

  /// No description provided for @perMonthLong.
  ///
  /// In en, this message translates to:
  /// **' / month'**
  String get perMonthLong;

  /// No description provided for @perMonthsShort.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{month} other{{n} months}}'**
  String perMonthsShort(int n);

  /// No description provided for @perMonths.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{month} other{{n} months}}'**
  String perMonths(int n);

  /// No description provided for @savingWorkout.
  ///
  /// In en, this message translates to:
  /// **'Saving...'**
  String get savingWorkout;

  /// No description provided for @saveWorkout.
  ///
  /// In en, this message translates to:
  /// **'Save workout'**
  String get saveWorkout;

  /// No description provided for @setupNeededTitle.
  ///
  /// In en, this message translates to:
  /// **'Setup not finished'**
  String get setupNeededTitle;

  /// No description provided for @setupNeededBody.
  ///
  /// In en, this message translates to:
  /// **'The app needs the database migrations run on the server before this screen can show real data. Run them, then open the app again.'**
  String get setupNeededBody;

  /// No description provided for @setupNeededSchema.
  ///
  /// In en, this message translates to:
  /// **'The database is missing its migrations'**
  String get setupNeededSchema;

  /// No description provided for @photoFailed.
  ///
  /// In en, this message translates to:
  /// **'The photo did not upload. Try again.'**
  String get photoFailed;

  /// No description provided for @profileNoName.
  ///
  /// In en, this message translates to:
  /// **'Your profile'**
  String get profileNoName;

  /// No description provided for @savingPhoto.
  ///
  /// In en, this message translates to:
  /// **'Uploading'**
  String get savingPhoto;

  /// No description provided for @photoNeedsConnection.
  ///
  /// In en, this message translates to:
  /// **'Connect the app to add a photo.'**
  String get photoNeedsConnection;

  /// No description provided for @profileRoleCoach.
  ///
  /// In en, this message translates to:
  /// **'Coach'**
  String get profileRoleCoach;

  /// No description provided for @profileRoleClient.
  ///
  /// In en, this message translates to:
  /// **'Client'**
  String get profileRoleClient;

  /// No description provided for @accountDetails.
  ///
  /// In en, this message translates to:
  /// **'ACCOUNT DETAILS'**
  String get accountDetails;

  /// No description provided for @profileName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get profileName;

  /// No description provided for @profilePhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get profilePhone;

  /// No description provided for @coachingDetails.
  ///
  /// In en, this message translates to:
  /// **'COACHING DETAILS'**
  String get coachingDetails;

  /// No description provided for @profileYears.
  ///
  /// In en, this message translates to:
  /// **'Experience'**
  String get profileYears;

  /// No description provided for @profileYearsValue.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{year} other{{n} years}}'**
  String profileYearsValue(int n);

  /// No description provided for @profileSpecialities.
  ///
  /// In en, this message translates to:
  /// **'Specialities'**
  String get profileSpecialities;

  /// No description provided for @profilePlanPrice.
  ///
  /// In en, this message translates to:
  /// **'Plan price'**
  String get profilePlanPrice;

  /// No description provided for @profileVerification.
  ///
  /// In en, this message translates to:
  /// **'ID'**
  String get profileVerification;

  /// No description provided for @profileOnFile.
  ///
  /// In en, this message translates to:
  /// **'On file'**
  String get profileOnFile;

  /// No description provided for @profileYourCoach.
  ///
  /// In en, this message translates to:
  /// **'YOUR COACH'**
  String get profileYourCoach;

  /// No description provided for @profileYourPlan.
  ///
  /// In en, this message translates to:
  /// **'YOUR PLAN'**
  String get profileYourPlan;

  /// No description provided for @profileNoCoach.
  ///
  /// In en, this message translates to:
  /// **'No coach yet'**
  String get profileNoCoach;

  /// No description provided for @profileNoPlan.
  ///
  /// In en, this message translates to:
  /// **'No plan yet'**
  String get profileNoPlan;

  /// No description provided for @profilePreferences.
  ///
  /// In en, this message translates to:
  /// **'PREFERENCES'**
  String get profilePreferences;

  /// No description provided for @profileMore.
  ///
  /// In en, this message translates to:
  /// **'MORE'**
  String get profileMore;

  /// No description provided for @loadErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Could not reach the server'**
  String get loadErrorTitle;

  /// No description provided for @loadErrorBody.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again. Nothing was lost.'**
  String get loadErrorBody;

  /// No description provided for @specialtyStrength.
  ///
  /// In en, this message translates to:
  /// **'Strength'**
  String get specialtyStrength;

  /// No description provided for @specialtyCardio.
  ///
  /// In en, this message translates to:
  /// **'Cardio'**
  String get specialtyCardio;

  /// No description provided for @specialtyYoga.
  ///
  /// In en, this message translates to:
  /// **'Yoga'**
  String get specialtyYoga;

  /// No description provided for @specialtyBoxing.
  ///
  /// In en, this message translates to:
  /// **'Boxing'**
  String get specialtyBoxing;

  /// No description provided for @specialtyNutrition.
  ///
  /// In en, this message translates to:
  /// **'Nutrition'**
  String get specialtyNutrition;

  /// No description provided for @specialtyRehab.
  ///
  /// In en, this message translates to:
  /// **'Rehab'**
  String get specialtyRehab;

  /// No description provided for @loadSlowTitle.
  ///
  /// In en, this message translates to:
  /// **'The server is taking a while'**
  String get loadSlowTitle;

  /// No description provided for @loadSlowBody.
  ///
  /// In en, this message translates to:
  /// **'The request took longer than expected. Try again in a moment. Nothing was lost.'**
  String get loadSlowBody;

  /// No description provided for @loadServerTitle.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong on our side'**
  String get loadServerTitle;

  /// No description provided for @loadServerBody.
  ///
  /// In en, this message translates to:
  /// **'The server returned an error. Try again shortly. Nothing was lost.'**
  String get loadServerBody;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retry;

  /// No description provided for @notificationsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No notifications yet'**
  String get notificationsEmptyTitle;

  /// No description provided for @chatEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No messages yet'**
  String get chatEmptyTitle;

  /// No description provided for @planCoachLine.
  ///
  /// In en, this message translates to:
  /// **'Coach: {name}'**
  String planCoachLine(String name);

  /// No description provided for @profileTitle.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profileTitle;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @languageStoredOnDevice.
  ///
  /// In en, this message translates to:
  /// **'Stored on this device. It stays after you close the app.'**
  String get languageStoredOnDevice;

  /// No description provided for @enterYourName.
  ///
  /// In en, this message translates to:
  /// **'Enter your name.'**
  String get enterYourName;

  /// No description provided for @enterValidEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get enterValidEmail;

  /// No description provided for @passwordTooShort.
  ///
  /// In en, this message translates to:
  /// **'The password needs at least 8 characters.'**
  String get passwordTooShort;

  /// No description provided for @passwordsDoNotMatch.
  ///
  /// In en, this message translates to:
  /// **'The two passwords do not match.'**
  String get passwordsDoNotMatch;

  /// No description provided for @confirmYourEmail.
  ///
  /// In en, this message translates to:
  /// **'Check your email and confirm the address, then sign in.'**
  String get confirmYourEmail;

  /// No description provided for @emailAlreadyUsed.
  ///
  /// In en, this message translates to:
  /// **'This email already has an account. Sign in instead.'**
  String get emailAlreadyUsed;

  /// No description provided for @passwordRejected.
  ///
  /// In en, this message translates to:
  /// **'The server refused that password. Try a stronger one.'**
  String get passwordRejected;

  /// No description provided for @signUpFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not create the account.'**
  String get signUpFailed;

  /// No description provided for @signUpNoBackend.
  ///
  /// In en, this message translates to:
  /// **'This build is not connected to the server, so no account was created.'**
  String get signUpNoBackend;

  /// No description provided for @signUpRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Too many confirmation emails in a short time. Wait an hour and try again.'**
  String get signUpRateLimited;

  /// No description provided for @signUpEmailRejected.
  ///
  /// In en, this message translates to:
  /// **'The server rejected that email address. Try another one.'**
  String get signUpEmailRejected;

  /// No description provided for @signUpNoConnection.
  ///
  /// In en, this message translates to:
  /// **'We could not reach the server. Check the connection and try again.'**
  String get signUpNoConnection;

  /// No description provided for @changeTheEmail.
  ///
  /// In en, this message translates to:
  /// **'Change the email'**
  String get changeTheEmail;

  /// No description provided for @accountCreatedAnswersPending.
  ///
  /// In en, this message translates to:
  /// **'Your account is created, but the answers did not save. Press again to finish.'**
  String get accountCreatedAnswersPending;

  /// No description provided for @noReviewsYet.
  ///
  /// In en, this message translates to:
  /// **'No reviews yet'**
  String get noReviewsYet;

  /// No description provided for @creatingAccount.
  ///
  /// In en, this message translates to:
  /// **'Creating...'**
  String get creatingAccount;

  /// No description provided for @nextWord.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get nextWord;

  /// No description provided for @passwordWord.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get passwordWord;

  /// No description provided for @confirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm Password'**
  String get confirmPassword;

  /// No description provided for @fullNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Full Name'**
  String get fullNameLabel;

  /// No description provided for @tabNotBuiltYet.
  ///
  /// In en, this message translates to:
  /// **'This part is not built yet.'**
  String get tabNotBuiltYet;

  /// No description provided for @enterWeight.
  ///
  /// In en, this message translates to:
  /// **'Enter your weight in kg.'**
  String get enterWeight;

  /// No description provided for @enterHeight.
  ///
  /// In en, this message translates to:
  /// **'Enter your height in cm.'**
  String get enterHeight;

  /// No description provided for @enterAge.
  ///
  /// In en, this message translates to:
  /// **'Enter your age.'**
  String get enterAge;

  /// No description provided for @weightKgLabel.
  ///
  /// In en, this message translates to:
  /// **'Weight (kg)'**
  String get weightKgLabel;

  /// No description provided for @heightCmLabel.
  ///
  /// In en, this message translates to:
  /// **'Height (cm)'**
  String get heightCmLabel;

  /// No description provided for @ageLabel.
  ///
  /// In en, this message translates to:
  /// **'Age'**
  String get ageLabel;

  /// No description provided for @chooseDays.
  ///
  /// In en, this message translates to:
  /// **'Choose how many days.'**
  String get chooseDays;

  /// No description provided for @days12.
  ///
  /// In en, this message translates to:
  /// **'1-2\nDays'**
  String get days12;

  /// No description provided for @days34.
  ///
  /// In en, this message translates to:
  /// **'3-4\nDays'**
  String get days34;

  /// No description provided for @days56.
  ///
  /// In en, this message translates to:
  /// **'5-6\nDays'**
  String get days56;

  /// No description provided for @days7.
  ///
  /// In en, this message translates to:
  /// **'7\nDays'**
  String get days7;

  /// No description provided for @finishWord.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get finishWord;

  /// No description provided for @progressTitle.
  ///
  /// In en, this message translates to:
  /// **'PROGRESS'**
  String get progressTitle;

  /// No description provided for @progressFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not read your log.'**
  String get progressFailed;

  /// No description provided for @progressSessions.
  ///
  /// In en, this message translates to:
  /// **'Sessions'**
  String get progressSessions;

  /// No description provided for @progressSets.
  ///
  /// In en, this message translates to:
  /// **'Sets'**
  String get progressSets;

  /// No description provided for @exercisesCountLabel.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{exercise} other{exercises}}'**
  String exercisesCountLabel(int n);

  /// No description provided for @setsCountLabel.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{set} other{sets}}'**
  String setsCountLabel(int n);

  /// No description provided for @progressVolume.
  ///
  /// In en, this message translates to:
  /// **'Volume'**
  String get progressVolume;

  /// No description provided for @progressThisWeek.
  ///
  /// In en, this message translates to:
  /// **'THIS WEEK'**
  String get progressThisWeek;

  /// No description provided for @progressRecent.
  ///
  /// In en, this message translates to:
  /// **'Recent sessions'**
  String get progressRecent;

  /// No description provided for @progressEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing logged yet. Your sets appear here as soon as you finish one.'**
  String get progressEmpty;

  /// No description provided for @weekdaySun.
  ///
  /// In en, this message translates to:
  /// **'Sun'**
  String get weekdaySun;

  /// No description provided for @weekdayMon.
  ///
  /// In en, this message translates to:
  /// **'Mon'**
  String get weekdayMon;

  /// No description provided for @weekdayTue.
  ///
  /// In en, this message translates to:
  /// **'Tue'**
  String get weekdayTue;

  /// No description provided for @weekdayWed.
  ///
  /// In en, this message translates to:
  /// **'Wed'**
  String get weekdayWed;

  /// No description provided for @weekdayThu.
  ///
  /// In en, this message translates to:
  /// **'Thu'**
  String get weekdayThu;

  /// No description provided for @weekdayFri.
  ///
  /// In en, this message translates to:
  /// **'Fri'**
  String get weekdayFri;

  /// No description provided for @weekdaySat.
  ///
  /// In en, this message translates to:
  /// **'Sat'**
  String get weekdaySat;

  /// No description provided for @chatTitle.
  ///
  /// In en, this message translates to:
  /// **'CHAT'**
  String get chatTitle;

  /// No description provided for @chatEmpty.
  ///
  /// In en, this message translates to:
  /// **'No messages yet. Say hello to your coach.'**
  String get chatEmpty;

  /// No description provided for @chatHint.
  ///
  /// In en, this message translates to:
  /// **'Write a message'**
  String get chatHint;

  /// No description provided for @chatSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get chatSend;

  /// No description provided for @chatFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not send.'**
  String get chatFailed;

  /// No description provided for @chatLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not read the conversation.'**
  String get chatLoadFailed;

  /// No description provided for @setsOnly.
  ///
  /// In en, this message translates to:
  /// **'{count} sets'**
  String setsOnly(int count);

  /// No description provided for @chatNotLive.
  ///
  /// In en, this message translates to:
  /// **'Not live. It reads when you open it.'**
  String get chatNotLive;

  /// No description provided for @chatYou.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get chatYou;

  /// No description provided for @chatLastMessage.
  ///
  /// In en, this message translates to:
  /// **'Last message {time}'**
  String chatLastMessage(String time);

  /// No description provided for @chatLoadedAt.
  ///
  /// In en, this message translates to:
  /// **'Last read at {time}'**
  String chatLoadedAt(String time);

  /// No description provided for @chatTyping.
  ///
  /// In en, this message translates to:
  /// **'Typing...'**
  String get chatTyping;

  /// No description provided for @chatQueued.
  ///
  /// In en, this message translates to:
  /// **'{count} not sent yet'**
  String chatQueued(int count);

  /// No description provided for @chatAttachPhoto.
  ///
  /// In en, this message translates to:
  /// **'Attach a photo'**
  String get chatAttachPhoto;

  /// No description provided for @attachPhoto.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get attachPhoto;

  /// No description provided for @attachVideo.
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get attachVideo;

  /// No description provided for @chatAttachmentFailed.
  ///
  /// In en, this message translates to:
  /// **'The photo did not send.'**
  String get chatAttachmentFailed;

  /// No description provided for @chatImageUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The photo could not be loaded'**
  String get chatImageUnavailable;

  /// No description provided for @chatPlayVideo.
  ///
  /// In en, this message translates to:
  /// **'Play the clip'**
  String get chatPlayVideo;

  /// No description provided for @chatVideoUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The clip is not showing'**
  String get chatVideoUnavailable;

  /// No description provided for @catalogueReadFailed.
  ///
  /// In en, this message translates to:
  /// **'The catalogue did not load.'**
  String get catalogueReadFailed;

  /// No description provided for @catalogueLoading.
  ///
  /// In en, this message translates to:
  /// **'Reading the catalogue...'**
  String get catalogueLoading;

  /// No description provided for @injuryLabelShort.
  ///
  /// In en, this message translates to:
  /// **'Injury or condition'**
  String get injuryLabelShort;

  /// No description provided for @demoCoachHeadline.
  ///
  /// In en, this message translates to:
  /// **'Strength coach'**
  String get demoCoachHeadline;

  /// No description provided for @demoClientsCount.
  ///
  /// In en, this message translates to:
  /// **'{count}k clients'**
  String demoClientsCount(String count);

  /// No description provided for @planMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get planMonthly;

  /// No description provided for @planThreeMonths.
  ///
  /// In en, this message translates to:
  /// **'3 Months'**
  String get planThreeMonths;

  /// No description provided for @demoSubscribePrice.
  ///
  /// In en, this message translates to:
  /// **'Subscribe · {price}/month'**
  String demoSubscribePrice(String price);

  /// No description provided for @bpBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get bpBack;

  /// No description provided for @bpChest.
  ///
  /// In en, this message translates to:
  /// **'Chest'**
  String get bpChest;

  /// No description provided for @bpUpperLegs.
  ///
  /// In en, this message translates to:
  /// **'Upper legs'**
  String get bpUpperLegs;

  /// No description provided for @bpLowerLegs.
  ///
  /// In en, this message translates to:
  /// **'Lower legs'**
  String get bpLowerLegs;

  /// No description provided for @bpWaist.
  ///
  /// In en, this message translates to:
  /// **'Waist'**
  String get bpWaist;

  /// No description provided for @bpArms.
  ///
  /// In en, this message translates to:
  /// **'Arms'**
  String get bpArms;

  /// No description provided for @bpShoulders.
  ///
  /// In en, this message translates to:
  /// **'Shoulders'**
  String get bpShoulders;

  /// No description provided for @bpCore.
  ///
  /// In en, this message translates to:
  /// **'Core'**
  String get bpCore;

  /// No description provided for @bpFullBody.
  ///
  /// In en, this message translates to:
  /// **'Full body'**
  String get bpFullBody;

  /// No description provided for @bpNeck.
  ///
  /// In en, this message translates to:
  /// **'Neck'**
  String get bpNeck;

  /// No description provided for @eqBarbell.
  ///
  /// In en, this message translates to:
  /// **'Barbell'**
  String get eqBarbell;

  /// No description provided for @eqDumbbell.
  ///
  /// In en, this message translates to:
  /// **'Dumbbell'**
  String get eqDumbbell;

  /// No description provided for @eqBodyWeight.
  ///
  /// In en, this message translates to:
  /// **'Body weight'**
  String get eqBodyWeight;

  /// No description provided for @eqLeverageMachine.
  ///
  /// In en, this message translates to:
  /// **'Leverage machine'**
  String get eqLeverageMachine;

  /// No description provided for @eqSledMachine.
  ///
  /// In en, this message translates to:
  /// **'Sled machine'**
  String get eqSledMachine;

  /// No description provided for @eqCable.
  ///
  /// In en, this message translates to:
  /// **'Cable'**
  String get eqCable;

  /// No description provided for @eqMachine.
  ///
  /// In en, this message translates to:
  /// **'Machine'**
  String get eqMachine;

  /// No description provided for @eqBands.
  ///
  /// In en, this message translates to:
  /// **'Bands'**
  String get eqBands;

  /// No description provided for @eqKettlebell.
  ///
  /// In en, this message translates to:
  /// **'Kettlebell'**
  String get eqKettlebell;

  /// No description provided for @eqSmithMachine.
  ///
  /// In en, this message translates to:
  /// **'Smith machine'**
  String get eqSmithMachine;

  /// No description provided for @eqStabilityBall.
  ///
  /// In en, this message translates to:
  /// **'Stability ball'**
  String get eqStabilityBall;

  /// No description provided for @eqEzBarbell.
  ///
  /// In en, this message translates to:
  /// **'EZ barbell'**
  String get eqEzBarbell;

  /// No description provided for @accountTypeTrain.
  ///
  /// In en, this message translates to:
  /// **'I want to\ntrain'**
  String get accountTypeTrain;

  /// No description provided for @accountTypeCoach.
  ///
  /// In en, this message translates to:
  /// **'I am a\ncoach'**
  String get accountTypeCoach;

  /// No description provided for @welcomeBackTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome back'**
  String get welcomeBackTitle;

  /// No description provided for @signInSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to your account and pick up where you left off.'**
  String get signInSubtitle;

  /// No description provided for @signingIn.
  ///
  /// In en, this message translates to:
  /// **'Signing in...'**
  String get signingIn;

  /// No description provided for @enterPassword.
  ///
  /// In en, this message translates to:
  /// **'Enter your password.'**
  String get enterPassword;

  /// No description provided for @signInFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not sign in.'**
  String get signInFailed;

  /// No description provided for @registerAsClient.
  ///
  /// In en, this message translates to:
  /// **'Create an account'**
  String get registerAsClient;

  /// No description provided for @goToSignIn.
  ///
  /// In en, this message translates to:
  /// **'I already have an account'**
  String get goToSignIn;

  /// No description provided for @registerTab.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get registerTab;

  /// No description provided for @signInTab.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signInTab;

  /// No description provided for @slideOneTitleAccent.
  ///
  /// In en, this message translates to:
  /// **'COACH'**
  String get slideOneTitleAccent;

  /// No description provided for @demoCoach1Name.
  ///
  /// In en, this message translates to:
  /// **'Ahmed Khaled'**
  String get demoCoach1Name;

  /// No description provided for @demoCoach2Name.
  ///
  /// In en, this message translates to:
  /// **'Omar Hassan'**
  String get demoCoach2Name;

  /// No description provided for @demoCoach3Name.
  ///
  /// In en, this message translates to:
  /// **'Karim Adel'**
  String get demoCoach3Name;

  /// No description provided for @roleStrength.
  ///
  /// In en, this message translates to:
  /// **'Strength Coach'**
  String get roleStrength;

  /// No description provided for @roleFatLoss.
  ///
  /// In en, this message translates to:
  /// **'Fat Loss Specialist'**
  String get roleFatLoss;

  /// No description provided for @roleCalisthenics.
  ///
  /// In en, this message translates to:
  /// **'Calisthenics Coach'**
  String get roleCalisthenics;

  /// No description provided for @filterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterAll;

  /// No description provided for @filterStrength.
  ///
  /// In en, this message translates to:
  /// **'Strength'**
  String get filterStrength;

  /// No description provided for @filterFatLoss.
  ///
  /// In en, this message translates to:
  /// **'Fat Loss'**
  String get filterFatLoss;

  /// No description provided for @filterCalisthenics.
  ///
  /// In en, this message translates to:
  /// **'Calisthenics'**
  String get filterCalisthenics;

  /// No description provided for @view.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get view;

  /// No description provided for @subscribedBadge.
  ///
  /// In en, this message translates to:
  /// **'Subscribed'**
  String get subscribedBadge;

  /// No description provided for @coachFallbackName.
  ///
  /// In en, this message translates to:
  /// **'Coach'**
  String get coachFallbackName;

  /// No description provided for @statYearsUnit.
  ///
  /// In en, this message translates to:
  /// **'yrs'**
  String get statYearsUnit;

  /// No description provided for @plansEmpty.
  ///
  /// In en, this message translates to:
  /// **'This coach has not put a membership up for sale yet. Ask him, or pick another coach.'**
  String get plansEmpty;

  /// No description provided for @plansFailed.
  ///
  /// In en, this message translates to:
  /// **'The memberships could not be loaded. Check your connection and try again.'**
  String get plansFailed;

  /// No description provided for @membershipsBannerTitle.
  ///
  /// In en, this message translates to:
  /// **'Your membership is with your coach'**
  String get membershipsBannerTitle;

  /// No description provided for @membershipsBannerBody.
  ///
  /// In en, this message translates to:
  /// **'He sets the tiers and the prices. A transfer receipt is reviewed before it counts.'**
  String get membershipsBannerBody;

  /// No description provided for @nextPaymentLabel.
  ///
  /// In en, this message translates to:
  /// **'NEXT PAYMENT'**
  String get nextPaymentLabel;

  /// No description provided for @statusLabel.
  ///
  /// In en, this message translates to:
  /// **'STATUS'**
  String get statusLabel;

  /// No description provided for @manageMembership.
  ///
  /// In en, this message translates to:
  /// **'MANAGE MEMBERSHIP'**
  String get manageMembership;

  /// No description provided for @talkToCoach.
  ///
  /// In en, this message translates to:
  /// **'MESSAGE YOUR COACH'**
  String get talkToCoach;

  /// No description provided for @statYearsCaption.
  ///
  /// In en, this message translates to:
  /// **'years'**
  String get statYearsCaption;

  /// No description provided for @statSessionsWeekCaption.
  ///
  /// In en, this message translates to:
  /// **'sessions/week'**
  String get statSessionsWeekCaption;

  /// No description provided for @statClientsUnit.
  ///
  /// In en, this message translates to:
  /// **'clients'**
  String get statClientsUnit;

  /// No description provided for @bestValue.
  ///
  /// In en, this message translates to:
  /// **'BEST VALUE'**
  String get bestValue;

  /// No description provided for @demoCoachBio.
  ///
  /// In en, this message translates to:
  /// **'Build muscle, burn fat and reach your fitness goals with personalized plans and expert guidance.'**
  String get demoCoachBio;

  /// No description provided for @pricePerMonth.
  ///
  /// In en, this message translates to:
  /// **'{price} / month'**
  String pricePerMonth(String price);

  /// No description provided for @onboardingTitleTwoA.
  ///
  /// In en, this message translates to:
  /// **'RUN TOWARDS A'**
  String get onboardingTitleTwoA;

  /// No description provided for @onboardingTitleTwoB.
  ///
  /// In en, this message translates to:
  /// **'HEALTHIER'**
  String get onboardingTitleTwoB;

  /// No description provided for @onboardingTitleTwoC.
  ///
  /// In en, this message translates to:
  /// **'YOU'**
  String get onboardingTitleTwoC;

  /// No description provided for @onboardingTitleThreeA.
  ///
  /// In en, this message translates to:
  /// **'EVERY REP'**
  String get onboardingTitleThreeA;

  /// No description provided for @onboardingTitleThreeB.
  ///
  /// In en, this message translates to:
  /// **'COUNTS'**
  String get onboardingTitleThreeB;

  /// No description provided for @onboardingTitleOne.
  ///
  /// In en, this message translates to:
  /// **'PICK YOUR'**
  String get onboardingTitleOne;

  /// No description provided for @onboardingBodyOne.
  ///
  /// In en, this message translates to:
  /// **'Real coaches, real plans,\nreal progress'**
  String get onboardingBodyOne;

  /// No description provided for @onboardingBodyTwo.
  ///
  /// In en, this message translates to:
  /// **'Every run, every set, tracked as you go.'**
  String get onboardingBodyTwo;

  /// No description provided for @onboardingBodyThree.
  ///
  /// In en, this message translates to:
  /// **'Photos, videos and numbers,\nin one place'**
  String get onboardingBodyThree;

  /// No description provided for @onboardingFinish.
  ///
  /// In en, this message translates to:
  /// **'GET STARTED'**
  String get onboardingFinish;

  /// No description provided for @formCheckRecord.
  ///
  /// In en, this message translates to:
  /// **'Record now'**
  String get formCheckRecord;

  /// No description provided for @formCheckPickClip.
  ///
  /// In en, this message translates to:
  /// **'Pick a clip'**
  String get formCheckPickClip;

  /// No description provided for @formCheckChangeClip.
  ///
  /// In en, this message translates to:
  /// **'Change clip'**
  String get formCheckChangeClip;

  /// No description provided for @formCheckSend.
  ///
  /// In en, this message translates to:
  /// **'Send to coach'**
  String get formCheckSend;

  /// No description provided for @formCheckSending.
  ///
  /// In en, this message translates to:
  /// **'Sending...'**
  String get formCheckSending;

  /// No description provided for @formCheckRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get formCheckRetry;

  /// No description provided for @formCheckNoteLabel.
  ///
  /// In en, this message translates to:
  /// **'Note for your coach (optional)'**
  String get formCheckNoteLabel;

  /// No description provided for @formCheckNoteHint.
  ///
  /// In en, this message translates to:
  /// **'What should he look at?'**
  String get formCheckNoteHint;

  /// No description provided for @formCheckHelper.
  ///
  /// In en, this message translates to:
  /// **'Record the set or pick a clip you already filmed. Your coach checks the form and replies in chat.'**
  String get formCheckHelper;

  /// No description provided for @formCheckReady.
  ///
  /// In en, this message translates to:
  /// **'Ready to send'**
  String get formCheckReady;

  /// No description provided for @formCheckUploadSlow.
  ///
  /// In en, this message translates to:
  /// **'The clip took too long to upload. Try again on a better connection, or send a shorter clip.'**
  String get formCheckUploadSlow;

  /// No description provided for @formCheckPreviewFailed.
  ///
  /// In en, this message translates to:
  /// **'This clip cannot be played on this phone. You can still send it to your coach.'**
  String get formCheckPreviewFailed;

  /// No description provided for @formCheckTooBig.
  ///
  /// In en, this message translates to:
  /// **'That clip is larger than 10 MB. Record it from the app, or pick a shorter clip.'**
  String get formCheckTooBig;

  /// No description provided for @formCheckCameraDenied.
  ///
  /// In en, this message translates to:
  /// **'Allow the camera for this app from the phone settings, then try again.'**
  String get formCheckCameraDenied;

  /// No description provided for @formCheckMissingBucket.
  ///
  /// In en, this message translates to:
  /// **'The clips storage is not set up on this project yet. Ask the club to finish the setup, then try again.'**
  String get formCheckMissingBucket;

  /// No description provided for @formCheckNoCoach.
  ///
  /// In en, this message translates to:
  /// **'No coach is linked to your account yet, so there is nobody to send this to.'**
  String get formCheckNoCoach;

  /// No description provided for @formCheckDemo.
  ///
  /// In en, this message translates to:
  /// **'Demo mode: nothing was sent.'**
  String get formCheckDemo;

  /// No description provided for @formCheckFailed.
  ///
  /// In en, this message translates to:
  /// **'Not sent:'**
  String get formCheckFailed;

  /// No description provided for @formCheckClipsTitle.
  ///
  /// In en, this message translates to:
  /// **'Form check clips'**
  String get formCheckClipsTitle;

  /// No description provided for @formCheckNoClips.
  ///
  /// In en, this message translates to:
  /// **'He has not sent a clip yet.'**
  String get formCheckNoClips;

  /// No description provided for @formCheckNoBackend.
  ///
  /// In en, this message translates to:
  /// **'Clips appear here once the app is connected.'**
  String get formCheckNoBackend;

  /// No description provided for @formCheckFileGone.
  ///
  /// In en, this message translates to:
  /// **'The file is no longer in storage.'**
  String get formCheckFileGone;

  /// No description provided for @formCheckWatched.
  ///
  /// In en, this message translates to:
  /// **'watched'**
  String get formCheckWatched;

  /// No description provided for @formCheckUnwatched.
  ///
  /// In en, this message translates to:
  /// **'not watched yet'**
  String get formCheckUnwatched;

  /// No description provided for @closeWord.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get closeWord;

  /// No description provided for @accountTypeTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose Account Type'**
  String get accountTypeTitle;

  /// No description provided for @accountTypeHint.
  ///
  /// In en, this message translates to:
  /// **'You can change this later from your profile.'**
  String get accountTypeHint;

  /// No description provided for @notifAnnouncementTitle.
  ///
  /// In en, this message translates to:
  /// **'A message from the FIT CLUB team'**
  String get notifAnnouncementTitle;

  /// No description provided for @notifApplicationApprovedTitle.
  ///
  /// In en, this message translates to:
  /// **'Your coach application was approved'**
  String get notifApplicationApprovedTitle;

  /// No description provided for @notifApplicationApprovedBody.
  ///
  /// In en, this message translates to:
  /// **'You are a coach now. Your clients will show up in your list.'**
  String get notifApplicationApprovedBody;

  /// No description provided for @notifApplicationRejectedTitle.
  ///
  /// In en, this message translates to:
  /// **'Your coach application was refused'**
  String get notifApplicationRejectedTitle;

  /// No description provided for @notifApplicationRejectedBody.
  ///
  /// In en, this message translates to:
  /// **'You can apply again with the documents it asks for.'**
  String get notifApplicationRejectedBody;

  /// No description provided for @notifSubscriptionApprovedTitle.
  ///
  /// In en, this message translates to:
  /// **'Your subscription is active'**
  String get notifSubscriptionApprovedTitle;

  /// No description provided for @notifSubscriptionApprovedBody.
  ///
  /// In en, this message translates to:
  /// **'Your plan is on your account now.'**
  String get notifSubscriptionApprovedBody;

  /// No description provided for @notifSubscriptionRejectedTitle.
  ///
  /// In en, this message translates to:
  /// **'Your receipt was refused'**
  String get notifSubscriptionRejectedTitle;

  /// No description provided for @notifSubscriptionRejectedBody.
  ///
  /// In en, this message translates to:
  /// **'Send a clear photo of the receipt and try again.'**
  String get notifSubscriptionRejectedBody;

  /// No description provided for @notificationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notificationsTitle;

  /// No description provided for @notificationsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing yet. Decisions on your application and your subscription land here.'**
  String get notificationsEmpty;

  /// No description provided for @notificationsMarkAllRead.
  ///
  /// In en, this message translates to:
  /// **'Mark all read'**
  String get notificationsMarkAllRead;

  /// No description provided for @notificationsUnread.
  ///
  /// In en, this message translates to:
  /// **'unread'**
  String get notificationsUnread;

  /// No description provided for @notificationsNoBackend.
  ///
  /// In en, this message translates to:
  /// **'Notifications appear here once the app is connected.'**
  String get notificationsNoBackend;

  /// No description provided for @newHere.
  ///
  /// In en, this message translates to:
  /// **'New here?'**
  String get newHere;

  /// No description provided for @todayWord.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get todayWord;

  /// No description provided for @yesterdayWord.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get yesterdayWord;

  /// No description provided for @month1.
  ///
  /// In en, this message translates to:
  /// **'Jan'**
  String get month1;

  /// No description provided for @month2.
  ///
  /// In en, this message translates to:
  /// **'Feb'**
  String get month2;

  /// No description provided for @month3.
  ///
  /// In en, this message translates to:
  /// **'Mar'**
  String get month3;

  /// No description provided for @month4.
  ///
  /// In en, this message translates to:
  /// **'Apr'**
  String get month4;

  /// No description provided for @month5.
  ///
  /// In en, this message translates to:
  /// **'May'**
  String get month5;

  /// No description provided for @month6.
  ///
  /// In en, this message translates to:
  /// **'Jun'**
  String get month6;

  /// No description provided for @month7.
  ///
  /// In en, this message translates to:
  /// **'Jul'**
  String get month7;

  /// No description provided for @month8.
  ///
  /// In en, this message translates to:
  /// **'Aug'**
  String get month8;

  /// No description provided for @month9.
  ///
  /// In en, this message translates to:
  /// **'Sep'**
  String get month9;

  /// No description provided for @month10.
  ///
  /// In en, this message translates to:
  /// **'Oct'**
  String get month10;

  /// No description provided for @month11.
  ///
  /// In en, this message translates to:
  /// **'Nov'**
  String get month11;

  /// No description provided for @month12.
  ///
  /// In en, this message translates to:
  /// **'Dec'**
  String get month12;

  /// No description provided for @homeTodayWorkout.
  ///
  /// In en, this message translates to:
  /// **'Today\'s workout'**
  String get homeTodayWorkout;

  /// No description provided for @homeWeeklyProgress.
  ///
  /// In en, this message translates to:
  /// **'Your weekly progress'**
  String get homeWeeklyProgress;

  /// No description provided for @homeCaloriesBurned.
  ///
  /// In en, this message translates to:
  /// **'Calories burned'**
  String get homeCaloriesBurned;

  /// No description provided for @homeStreak.
  ///
  /// In en, this message translates to:
  /// **'Streak'**
  String get homeStreak;

  /// No description provided for @homeKcalValue.
  ///
  /// In en, this message translates to:
  /// **'{kcal} kcal'**
  String homeKcalValue(int kcal);

  /// No description provided for @homeDaysValue.
  ///
  /// In en, this message translates to:
  /// **'{days} days'**
  String homeDaysValue(int days);

  /// No description provided for @homeFactLine.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min • {exercises} exercises'**
  String homeFactLine(int minutes, int exercises);

  /// No description provided for @homeNoCoachYet.
  ///
  /// In en, this message translates to:
  /// **'No coach yet'**
  String get homeNoCoachYet;

  /// No description provided for @homeFindCoach.
  ///
  /// In en, this message translates to:
  /// **'Find a coach to get a plan'**
  String get homeFindCoach;

  /// No description provided for @homeNothingToday.
  ///
  /// In en, this message translates to:
  /// **'Nothing scheduled today'**
  String get homeNothingToday;

  /// No description provided for @homeSessionToCome.
  ///
  /// In en, this message translates to:
  /// **'Session details to come'**
  String get homeSessionToCome;

  /// No description provided for @homeRestDay.
  ///
  /// In en, this message translates to:
  /// **'Rest day'**
  String get homeRestDay;

  /// No description provided for @homeNotTracked.
  ///
  /// In en, this message translates to:
  /// **'not tracked'**
  String get homeNotTracked;

  /// No description provided for @homeMinutesOnly.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String homeMinutesOnly(int minutes);

  /// No description provided for @homeExercisesOnly.
  ///
  /// In en, this message translates to:
  /// **'{exercises} exercises'**
  String homeExercisesOnly(int exercises);

  /// No description provided for @demoPushDay.
  ///
  /// In en, this message translates to:
  /// **'Push Day'**
  String get demoPushDay;

  /// No description provided for @goalLoseWeight.
  ///
  /// In en, this message translates to:
  /// **'Lose Weight'**
  String get goalLoseWeight;

  /// No description provided for @goalBuildMuscle.
  ///
  /// In en, this message translates to:
  /// **'Build Muscle'**
  String get goalBuildMuscle;

  /// No description provided for @goalGetFit.
  ///
  /// In en, this message translates to:
  /// **'Get Fit'**
  String get goalGetFit;

  /// No description provided for @goalStayHealthy.
  ///
  /// In en, this message translates to:
  /// **'Stay Healthy'**
  String get goalStayHealthy;

  /// No description provided for @planBasicDescription.
  ///
  /// In en, this message translates to:
  /// **'The program and the log, on your own.'**
  String get planBasicDescription;

  /// No description provided for @planBasicFeatureOne.
  ///
  /// In en, this message translates to:
  /// **'A training program from your coach'**
  String get planBasicFeatureOne;

  /// No description provided for @planBasicFeatureTwo.
  ///
  /// In en, this message translates to:
  /// **'Exercise library and logs'**
  String get planBasicFeatureTwo;

  /// No description provided for @planProDescription.
  ///
  /// In en, this message translates to:
  /// **'Program plus a monthly review.'**
  String get planProDescription;

  /// No description provided for @planProFeatureOne.
  ///
  /// In en, this message translates to:
  /// **'Everything in Basic'**
  String get planProFeatureOne;

  /// No description provided for @planProFeatureTwo.
  ///
  /// In en, this message translates to:
  /// **'Monthly check-in with your coach'**
  String get planProFeatureTwo;

  /// No description provided for @planProFeatureThree.
  ///
  /// In en, this message translates to:
  /// **'Meal photo review'**
  String get planProFeatureThree;

  /// No description provided for @planEliteDescription.
  ///
  /// In en, this message translates to:
  /// **'Direct access, adjusted every week.'**
  String get planEliteDescription;

  /// No description provided for @planEliteFeatureOne.
  ///
  /// In en, this message translates to:
  /// **'Everything in Pro'**
  String get planEliteFeatureOne;

  /// No description provided for @planEliteFeatureTwo.
  ///
  /// In en, this message translates to:
  /// **'Weekly plan adjustments'**
  String get planEliteFeatureTwo;

  /// No description provided for @planEliteFeatureThree.
  ///
  /// In en, this message translates to:
  /// **'Direct chat with your coach'**
  String get planEliteFeatureThree;

  /// No description provided for @checkoutPrice.
  ///
  /// In en, this message translates to:
  /// **'Price'**
  String get checkoutPrice;

  /// No description provided for @checkoutBilled.
  ///
  /// In en, this message translates to:
  /// **'Billed'**
  String get checkoutBilled;

  /// No description provided for @checkoutPerMonth.
  ///
  /// In en, this message translates to:
  /// **'/ month'**
  String get checkoutPerMonth;

  /// No description provided for @checkoutPerMonths.
  ///
  /// In en, this message translates to:
  /// **'/ {months} months'**
  String checkoutPerMonths(int months);

  /// No description provided for @checkoutMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get checkoutMonthly;

  /// No description provided for @checkoutEveryMonths.
  ///
  /// In en, this message translates to:
  /// **'Every {months} months'**
  String checkoutEveryMonths(int months);

  /// No description provided for @checkoutSessions.
  ///
  /// In en, this message translates to:
  /// **'Sessions'**
  String get checkoutSessions;

  /// No description provided for @checkoutSessionsAMonth.
  ///
  /// In en, this message translates to:
  /// **'{count} a month'**
  String checkoutSessionsAMonth(int count);

  /// No description provided for @checkoutParked.
  ///
  /// In en, this message translates to:
  /// **'No payment provider is connected to the app yet. Nothing is charged and no card details are collected here; the way to pay today is a transfer, with the receipt sent to your coach.'**
  String get checkoutParked;

  /// No description provided for @pickerBodyPart.
  ///
  /// In en, this message translates to:
  /// **'Body part'**
  String get pickerBodyPart;

  /// No description provided for @pickerEquipment.
  ///
  /// In en, this message translates to:
  /// **'Equipment'**
  String get pickerEquipment;

  /// No description provided for @muscleFront.
  ///
  /// In en, this message translates to:
  /// **'Front'**
  String get muscleFront;

  /// No description provided for @muscleBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get muscleBack;

  /// No description provided for @musclePrimary.
  ///
  /// In en, this message translates to:
  /// **'Primary'**
  String get musclePrimary;

  /// No description provided for @muscleSecondary.
  ///
  /// In en, this message translates to:
  /// **'Secondary'**
  String get muscleSecondary;

  /// No description provided for @targetsWeight.
  ///
  /// In en, this message translates to:
  /// **'Weight'**
  String get targetsWeight;

  /// No description provided for @targetsGoal.
  ///
  /// In en, this message translates to:
  /// **'Goal'**
  String get targetsGoal;

  /// No description provided for @targetsTrainingDays.
  ///
  /// In en, this message translates to:
  /// **'Training days'**
  String get targetsTrainingDays;

  /// No description provided for @targetsSuggestion.
  ///
  /// In en, this message translates to:
  /// **'THE SUGGESTION'**
  String get targetsSuggestion;

  /// No description provided for @targetsChanged.
  ///
  /// In en, this message translates to:
  /// **'YOUR NUMBERS (CHANGED)'**
  String get targetsChanged;

  /// No description provided for @targetsCalories.
  ///
  /// In en, this message translates to:
  /// **'Calories'**
  String get targetsCalories;

  /// No description provided for @targetsCarbs.
  ///
  /// In en, this message translates to:
  /// **'Carbs (g)'**
  String get targetsCarbs;

  /// No description provided for @targetsFat.
  ///
  /// In en, this message translates to:
  /// **'Fat (g)'**
  String get targetsFat;

  /// No description provided for @targetsApprove.
  ///
  /// In en, this message translates to:
  /// **'Approve these targets'**
  String get targetsApprove;

  /// No description provided for @targetsDaysAWeek.
  ///
  /// In en, this message translates to:
  /// **'{days} a week'**
  String targetsDaysAWeek(int days);

  /// No description provided for @targetsWeightKg.
  ///
  /// In en, this message translates to:
  /// **'{kg} kg'**
  String targetsWeightKg(String kg);

  /// No description provided for @demoPullDay.
  ///
  /// In en, this message translates to:
  /// **'Pull Day'**
  String get demoPullDay;

  /// No description provided for @demoLegsDay.
  ///
  /// In en, this message translates to:
  /// **'Legs'**
  String get demoLegsDay;

  /// No description provided for @demoRestDay.
  ///
  /// In en, this message translates to:
  /// **'Rest Day'**
  String get demoRestDay;

  /// No description provided for @demoFullBody.
  ///
  /// In en, this message translates to:
  /// **'Full Body'**
  String get demoFullBody;

  /// No description provided for @demoProgramTitle.
  ///
  /// In en, this message translates to:
  /// **'Mahmoud - 4 week build'**
  String get demoProgramTitle;

  /// No description provided for @clientPlanEmpty.
  ///
  /// In en, this message translates to:
  /// **'Your coach has not sent a plan yet. It will appear here as soon as he does.'**
  String get clientPlanEmpty;

  /// No description provided for @creditsIntro.
  ///
  /// In en, this message translates to:
  /// **'Exercise clips are uploaded by coaches and hosted in our own storage. No third-party exercise media is redistributed in this app.'**
  String get creditsIntro;

  /// No description provided for @creditsFlutter.
  ///
  /// In en, this message translates to:
  /// **'Flutter and the packages listed in pubspec.yaml, each under its own licence.'**
  String get creditsFlutter;

  /// No description provided for @sessionWord.
  ///
  /// In en, this message translates to:
  /// **'Session'**
  String get sessionWord;

  /// No description provided for @notAnswered.
  ///
  /// In en, this message translates to:
  /// **'not answered'**
  String get notAnswered;

  /// No description provided for @goalLoseWeightLower.
  ///
  /// In en, this message translates to:
  /// **'Lose weight'**
  String get goalLoseWeightLower;

  /// No description provided for @goalBuildMuscleLower.
  ///
  /// In en, this message translates to:
  /// **'Build muscle'**
  String get goalBuildMuscleLower;

  /// No description provided for @goalGetInShape.
  ///
  /// In en, this message translates to:
  /// **'Get in shape'**
  String get goalGetInShape;

  /// No description provided for @goalGeneralFitness.
  ///
  /// In en, this message translates to:
  /// **'General fitness'**
  String get goalGeneralFitness;

  /// No description provided for @clientDetailNoAnswers.
  ///
  /// In en, this message translates to:
  /// **'No answers yet. He has not filled the questionnaire, so there is nothing here to build a plan from.'**
  String get clientDetailNoAnswers;

  /// No description provided for @clientDetailNothingReported.
  ///
  /// In en, this message translates to:
  /// **'Nothing reported.'**
  String get clientDetailNothingReported;

  /// No description provided for @kcalOfTarget.
  ///
  /// In en, this message translates to:
  /// **'kcal / {kcal}'**
  String kcalOfTarget(int kcal);

  /// No description provided for @todayWorkoutCaps.
  ///
  /// In en, this message translates to:
  /// **'TODAY\'S WORKOUT'**
  String get todayWorkoutCaps;

  /// No description provided for @setsByRepsText.
  ///
  /// In en, this message translates to:
  /// **'{sets} SETS X {reps} REPS'**
  String setsByRepsText(int sets, String reps);

  /// No description provided for @setsByReps.
  ///
  /// In en, this message translates to:
  /// **'{sets} SETS X {reps} REPS'**
  String setsByReps(int sets, int reps);

  /// No description provided for @workoutSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'We could not save this workout. Try again.'**
  String get workoutSaveFailed;

  /// No description provided for @goToLogin.
  ///
  /// In en, this message translates to:
  /// **'Go to Login'**
  String get goToLogin;

  /// No description provided for @verifyEmailTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm your email'**
  String get verifyEmailTitle;

  /// No description provided for @verifyEmailBody.
  ///
  /// In en, this message translates to:
  /// **'We sent a six-digit code to your email address. Enter it here to finish creating your account.'**
  String get verifyEmailBody;

  /// No description provided for @codeWord.
  ///
  /// In en, this message translates to:
  /// **'Six-digit code'**
  String get codeWord;

  /// No description provided for @verifyAction.
  ///
  /// In en, this message translates to:
  /// **'Verify'**
  String get verifyAction;

  /// No description provided for @resendCode.
  ///
  /// In en, this message translates to:
  /// **'Send a new code'**
  String get resendCode;

  /// No description provided for @codeSent.
  ///
  /// In en, this message translates to:
  /// **'A new code is on its way.'**
  String get codeSent;

  /// No description provided for @codeRejected.
  ///
  /// In en, this message translates to:
  /// **'That code is wrong or has expired.'**
  String get codeRejected;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot your password?'**
  String get forgotPassword;

  /// No description provided for @forgotTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset your password'**
  String get forgotTitle;

  /// No description provided for @forgotBody.
  ///
  /// In en, this message translates to:
  /// **'Enter the email on your account and we will send a six-digit code.'**
  String get forgotBody;

  /// No description provided for @sendCode.
  ///
  /// In en, this message translates to:
  /// **'Send the code'**
  String get sendCode;

  /// No description provided for @resetTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a new password'**
  String get resetTitle;

  /// No description provided for @newPasswordWord.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get newPasswordWord;

  /// No description provided for @resetAction.
  ///
  /// In en, this message translates to:
  /// **'Save and sign in'**
  String get resetAction;

  /// No description provided for @resetDone.
  ///
  /// In en, this message translates to:
  /// **'Password updated. Opening your account.'**
  String get resetDone;

  /// No description provided for @priceLabel.
  ///
  /// In en, this message translates to:
  /// **'PRICE'**
  String get priceLabel;

  /// No description provided for @statusActiveLabel.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get statusActiveLabel;

  /// No description provided for @statusPendingLabel.
  ///
  /// In en, this message translates to:
  /// **'Pending review'**
  String get statusPendingLabel;

  /// No description provided for @statusExpiredLabel.
  ///
  /// In en, this message translates to:
  /// **'Ended'**
  String get statusExpiredLabel;

  /// No description provided for @manageSheetBody.
  ///
  /// In en, this message translates to:
  /// **'A plan change is made with your coach. Send him a message and he will review it.'**
  String get manageSheetBody;

  /// No description provided for @workoutPlanLabel.
  ///
  /// In en, this message translates to:
  /// **'WORKOUT PLAN'**
  String get workoutPlanLabel;

  /// No description provided for @todaysWorkout.
  ///
  /// In en, this message translates to:
  /// **'TODAY\'S WORKOUT'**
  String get todaysWorkout;

  /// No description provided for @setsReps.
  ///
  /// In en, this message translates to:
  /// **'{sets} × {reps}'**
  String setsReps(int sets, String reps);

  /// No description provided for @restDayBody.
  ///
  /// In en, this message translates to:
  /// **'No workout is scheduled for today. Your coach will schedule your next session.'**
  String get restDayBody;

  /// No description provided for @sessionEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Your coach has not added exercises to this session yet.'**
  String get sessionEmptyBody;

  /// No description provided for @openWorkout.
  ///
  /// In en, this message translates to:
  /// **'Open session'**
  String get openWorkout;

  /// No description provided for @homeFailed.
  ///
  /// In en, this message translates to:
  /// **'We could not load your data right now.'**
  String get homeFailed;

  /// No description provided for @availableLabel.
  ///
  /// In en, this message translates to:
  /// **'AVAILABLE'**
  String get availableLabel;

  /// No description provided for @thisWeekLabel.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get thisWeekLabel;

  /// No description provided for @nextSessionsLabel.
  ///
  /// In en, this message translates to:
  /// **'Your next sessions'**
  String get nextSessionsLabel;

  /// No description provided for @nothingScheduled.
  ///
  /// In en, this message translates to:
  /// **'Your coach has not scheduled anything this week yet.'**
  String get nothingScheduled;

  /// No description provided for @scheduledState.
  ///
  /// In en, this message translates to:
  /// **'Scheduled'**
  String get scheduledState;

  /// No description provided for @doneState.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get doneState;

  /// No description provided for @focusLabel.
  ///
  /// In en, this message translates to:
  /// **'FOCUS'**
  String get focusLabel;

  /// No description provided for @setsRepsFull.
  ///
  /// In en, this message translates to:
  /// **'{sets} SETS × {reps} REPS'**
  String setsRepsFull(int sets, String reps);

  /// No description provided for @workoutFailed.
  ///
  /// In en, this message translates to:
  /// **'We could not load this workout right now.'**
  String get workoutFailed;

  /// No description provided for @programmeLabel.
  ///
  /// In en, this message translates to:
  /// **'PROGRAMME'**
  String get programmeLabel;

  /// No description provided for @programmeFailed.
  ///
  /// In en, this message translates to:
  /// **'We could not load your programme right now.'**
  String get programmeFailed;

  /// No description provided for @programmeEmpty.
  ///
  /// In en, this message translates to:
  /// **'Your coach has not put sessions in this week of the programme yet.'**
  String get programmeEmpty;

  /// No description provided for @restBetweenSets.
  ///
  /// In en, this message translates to:
  /// **'{seconds}s rest'**
  String restBetweenSets(int seconds);

  /// No description provided for @allCoaches.
  ///
  /// In en, this message translates to:
  /// **'All Coaches'**
  String get allCoaches;

  /// No description provided for @coachesSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search coaches'**
  String get coachesSearchHint;

  /// No description provided for @coachesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No coach matches that.'**
  String get coachesEmpty;

  /// No description provided for @startSession.
  ///
  /// In en, this message translates to:
  /// **'START SESSION'**
  String get startSession;

  /// No description provided for @restLabel.
  ///
  /// In en, this message translates to:
  /// **'Rest'**
  String get restLabel;

  /// No description provided for @skipRest.
  ///
  /// In en, this message translates to:
  /// **'Skip rest'**
  String get skipRest;

  /// No description provided for @sessionSavedTitle.
  ///
  /// In en, this message translates to:
  /// **'Session saved'**
  String get sessionSavedTitle;

  /// No description provided for @sessionSavedBody.
  ///
  /// In en, this message translates to:
  /// **'Every set you ticked is in your progress.'**
  String get sessionSavedBody;

  /// No description provided for @sessionStartFailed.
  ///
  /// In en, this message translates to:
  /// **'We could not start this session right now.'**
  String get sessionStartFailed;

  /// No description provided for @sessionFinishFailed.
  ///
  /// In en, this message translates to:
  /// **'We could not save the session. Your sets are safe; try again.'**
  String get sessionFinishFailed;

  /// No description provided for @doneWord.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get doneWord;

  /// No description provided for @navAllScreens.
  ///
  /// In en, this message translates to:
  /// **'All screens'**
  String get navAllScreens;

  /// No description provided for @navCredits.
  ///
  /// In en, this message translates to:
  /// **'Credits'**
  String get navCredits;

  /// No description provided for @navContinueToQuestionnaire.
  ///
  /// In en, this message translates to:
  /// **'Continue to the questionnaire'**
  String get navContinueToQuestionnaire;

  /// No description provided for @navFindACoach.
  ///
  /// In en, this message translates to:
  /// **'Find a coach'**
  String get navFindACoach;

  /// No description provided for @navProgramWeek.
  ///
  /// In en, this message translates to:
  /// **'Program week'**
  String get navProgramWeek;

  /// No description provided for @navWorkoutDetail.
  ///
  /// In en, this message translates to:
  /// **'Workout detail'**
  String get navWorkoutDetail;

  /// No description provided for @navWorkoutBrowse.
  ///
  /// In en, this message translates to:
  /// **'Workout browse'**
  String get navWorkoutBrowse;

  /// No description provided for @navMuscleMap.
  ///
  /// In en, this message translates to:
  /// **'Muscle map'**
  String get navMuscleMap;

  /// No description provided for @navWorkoutPlan.
  ///
  /// In en, this message translates to:
  /// **'Workout plan'**
  String get navWorkoutPlan;

  /// No description provided for @navSectionStart.
  ///
  /// In en, this message translates to:
  /// **'Start and account'**
  String get navSectionStart;

  /// No description provided for @navSectionCoaches.
  ///
  /// In en, this message translates to:
  /// **'Coaches and memberships'**
  String get navSectionCoaches;

  /// No description provided for @navSectionWorkouts.
  ///
  /// In en, this message translates to:
  /// **'Home and workouts'**
  String get navSectionWorkouts;

  /// No description provided for @navSectionPlan.
  ///
  /// In en, this message translates to:
  /// **'Plan'**
  String get navSectionPlan;

  /// No description provided for @navSectionYou.
  ///
  /// In en, this message translates to:
  /// **'Meals, progress and profile'**
  String get navSectionYou;

  /// No description provided for @navSectionTools.
  ///
  /// In en, this message translates to:
  /// **'Coach tools'**
  String get navSectionTools;

  /// No description provided for @navSplash.
  ///
  /// In en, this message translates to:
  /// **'Splash'**
  String get navSplash;

  /// No description provided for @navOnboarding.
  ///
  /// In en, this message translates to:
  /// **'Onboarding'**
  String get navOnboarding;

  /// No description provided for @navAccountType.
  ///
  /// In en, this message translates to:
  /// **'Account type'**
  String get navAccountType;

  /// No description provided for @navSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get navSignIn;

  /// No description provided for @navRegister.
  ///
  /// In en, this message translates to:
  /// **'Register'**
  String get navRegister;

  /// No description provided for @navResetPassword.
  ///
  /// In en, this message translates to:
  /// **'Reset password'**
  String get navResetPassword;

  /// No description provided for @navVerifyEmail.
  ///
  /// In en, this message translates to:
  /// **'Verify email'**
  String get navVerifyEmail;

  /// No description provided for @navJourneyIntro.
  ///
  /// In en, this message translates to:
  /// **'Journey intro'**
  String get navJourneyIntro;

  /// No description provided for @navQuestionnaire.
  ///
  /// In en, this message translates to:
  /// **'Questionnaire'**
  String get navQuestionnaire;

  /// No description provided for @navRegistrationSuccess.
  ///
  /// In en, this message translates to:
  /// **'Registration success'**
  String get navRegistrationSuccess;

  /// No description provided for @navCoaches.
  ///
  /// In en, this message translates to:
  /// **'Coaches'**
  String get navCoaches;

  /// No description provided for @navCoachProfile.
  ///
  /// In en, this message translates to:
  /// **'Coach profile'**
  String get navCoachProfile;

  /// No description provided for @navMembershipCheckout.
  ///
  /// In en, this message translates to:
  /// **'Membership checkout'**
  String get navMembershipCheckout;

  /// No description provided for @navCheckoutAlternate.
  ///
  /// In en, this message translates to:
  /// **'Checkout (alternate)'**
  String get navCheckoutAlternate;

  /// No description provided for @navMemberships.
  ///
  /// In en, this message translates to:
  /// **'Memberships'**
  String get navMemberships;

  /// No description provided for @navWorkoutDetailScreen.
  ///
  /// In en, this message translates to:
  /// **'Workout detail'**
  String get navWorkoutDetailScreen;

  /// No description provided for @navActiveSession.
  ///
  /// In en, this message translates to:
  /// **'Active session'**
  String get navActiveSession;

  /// No description provided for @navSessionLog.
  ///
  /// In en, this message translates to:
  /// **'Session log'**
  String get navSessionLog;

  /// No description provided for @navWorkoutBrowseScreen.
  ///
  /// In en, this message translates to:
  /// **'Workout browse'**
  String get navWorkoutBrowseScreen;

  /// No description provided for @navExerciseDetail.
  ///
  /// In en, this message translates to:
  /// **'Exercise detail'**
  String get navExerciseDetail;

  /// No description provided for @navMuscleMapScreen.
  ///
  /// In en, this message translates to:
  /// **'Muscle map'**
  String get navMuscleMapScreen;

  /// No description provided for @navExercisePicker.
  ///
  /// In en, this message translates to:
  /// **'Exercise picker'**
  String get navExercisePicker;

  /// No description provided for @navPushDay.
  ///
  /// In en, this message translates to:
  /// **'Push day'**
  String get navPushDay;

  /// No description provided for @navWorkoutPlanScreen.
  ///
  /// In en, this message translates to:
  /// **'Workout plan'**
  String get navWorkoutPlanScreen;

  /// No description provided for @navYourPlan.
  ///
  /// In en, this message translates to:
  /// **'Your plan'**
  String get navYourPlan;

  /// No description provided for @navClientPlanScreen.
  ///
  /// In en, this message translates to:
  /// **'Client plan'**
  String get navClientPlanScreen;

  /// No description provided for @navProgramme.
  ///
  /// In en, this message translates to:
  /// **'Programme'**
  String get navProgramme;

  /// No description provided for @navProgramWeekScreen.
  ///
  /// In en, this message translates to:
  /// **'Program week'**
  String get navProgramWeekScreen;

  /// No description provided for @navMeals.
  ///
  /// In en, this message translates to:
  /// **'Meals'**
  String get navMeals;

  /// No description provided for @navMealCheckIn.
  ///
  /// In en, this message translates to:
  /// **'Meal check-in'**
  String get navMealCheckIn;

  /// No description provided for @navFormCheck.
  ///
  /// In en, this message translates to:
  /// **'Form check'**
  String get navFormCheck;

  /// No description provided for @navNotifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get navNotifications;

  /// No description provided for @navCreditsScreen.
  ///
  /// In en, this message translates to:
  /// **'Credits'**
  String get navCreditsScreen;

  /// No description provided for @navTargets.
  ///
  /// In en, this message translates to:
  /// **'Targets'**
  String get navTargets;

  /// No description provided for @navWorkoutBuilder.
  ///
  /// In en, this message translates to:
  /// **'Workout builder'**
  String get navWorkoutBuilder;

  /// No description provided for @membershipDetailTitle.
  ///
  /// In en, this message translates to:
  /// **'Memberships'**
  String get membershipDetailTitle;

  /// No description provided for @membershipChooseTier.
  ///
  /// In en, this message translates to:
  /// **'Choose a tier'**
  String get membershipChooseTier;

  /// No description provided for @membershipTransferReceipt.
  ///
  /// In en, this message translates to:
  /// **'Transfer receipt'**
  String get membershipTransferReceipt;

  /// No description provided for @membershipReceiptHint.
  ///
  /// In en, this message translates to:
  /// **'A photo or a PDF of the transfer'**
  String get membershipReceiptHint;

  /// No description provided for @membershipChooseFile.
  ///
  /// In en, this message translates to:
  /// **'Choose'**
  String get membershipChooseFile;

  /// No description provided for @membershipUploaded.
  ///
  /// In en, this message translates to:
  /// **'Uploaded'**
  String get membershipUploaded;

  /// No description provided for @membershipSendRequest.
  ///
  /// In en, this message translates to:
  /// **'Send request'**
  String get membershipSendRequest;

  /// No description provided for @membershipRequestSent.
  ///
  /// In en, this message translates to:
  /// **'Request sent'**
  String get membershipRequestSent;

  /// No description provided for @membershipRequestSentBody.
  ///
  /// In en, this message translates to:
  /// **'Request sent. The club checks the transfer and starts the plan.'**
  String get membershipRequestSentBody;

  /// No description provided for @navMembershipDetail.
  ///
  /// In en, this message translates to:
  /// **'Membership detail'**
  String get navMembershipDetail;

  /// No description provided for @plansSessionExpired.
  ///
  /// In en, this message translates to:
  /// **'Your session ended. Sign in again to see the memberships.'**
  String get plansSessionExpired;

  /// No description provided for @statWeekSuffix.
  ///
  /// In en, this message translates to:
  /// **' / Week'**
  String get statWeekSuffix;

  /// How many reviews a coach's rating is built from
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 review} other{{count} reviews}}'**
  String membershipReviews(num count);

  /// No description provided for @shareFailed.
  ///
  /// In en, this message translates to:
  /// **'The picture could not be made. Try again.'**
  String get shareFailed;

  /// No description provided for @membershipSelected.
  ///
  /// In en, this message translates to:
  /// **'Selected'**
  String get membershipSelected;

  /// No description provided for @membershipViewDetails.
  ///
  /// In en, this message translates to:
  /// **'View details'**
  String get membershipViewDetails;

  /// No description provided for @membershipSelect.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get membershipSelect;

  /// No description provided for @membershipContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue with membership'**
  String get membershipContinue;

  /// No description provided for @chatRefusedTitle.
  ///
  /// In en, this message translates to:
  /// **'The chat is not open yet'**
  String get chatRefusedTitle;

  /// No description provided for @workoutGone.
  ///
  /// In en, this message translates to:
  /// **'This workout is not available any more'**
  String get workoutGone;

  /// No description provided for @profileUpdate.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get profileUpdate;

  /// No description provided for @profileSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving...'**
  String get profileSaving;

  /// No description provided for @profileSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved.'**
  String get profileSaved;

  /// No description provided for @profileSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save. Try again.'**
  String get profileSaveFailed;

  /// No description provided for @profileSaveNetwork.
  ///
  /// In en, this message translates to:
  /// **'No connection. Nothing was saved.'**
  String get profileSaveNetwork;

  /// No description provided for @profileSaveInvalid.
  ///
  /// In en, this message translates to:
  /// **'Check the name and the phone, then try again.'**
  String get profileSaveInvalid;

  /// No description provided for @profileNameRequired.
  ///
  /// In en, this message translates to:
  /// **'The name cannot be empty.'**
  String get profileNameRequired;

  /// No description provided for @profilePhoneInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a phone number, or leave it empty.'**
  String get profilePhoneInvalid;

  /// No description provided for @homeNutritionTitle.
  ///
  /// In en, this message translates to:
  /// **'Your nutrition plan'**
  String get homeNutritionTitle;

  /// No description provided for @homeNutritionKcal.
  ///
  /// In en, this message translates to:
  /// **'kcal today'**
  String get homeNutritionKcal;

  /// No description provided for @mineTag.
  ///
  /// In en, this message translates to:
  /// **'Mine'**
  String get mineTag;

  /// No description provided for @noCoachPlanTitle.
  ///
  /// In en, this message translates to:
  /// **'No plan from your coach'**
  String get noCoachPlanTitle;

  /// No description provided for @noCoachPlanBody.
  ///
  /// In en, this message translates to:
  /// **'Build your own: pick the exercises, set the sets, the reps and the weight, save it and start training.'**
  String get noCoachPlanBody;

  /// No description provided for @buildOwnPlan.
  ///
  /// In en, this message translates to:
  /// **'Build your own plan'**
  String get buildOwnPlan;

  /// No description provided for @setsWord.
  ///
  /// In en, this message translates to:
  /// **'Sets'**
  String get setsWord;

  /// No description provided for @repsWord.
  ///
  /// In en, this message translates to:
  /// **'Reps'**
  String get repsWord;

  /// No description provided for @setColumnWord.
  ///
  /// In en, this message translates to:
  /// **'Set'**
  String get setColumnWord;

  /// No description provided for @previousColumnWord.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get previousColumnWord;

  /// No description provided for @rangeColumnWord.
  ///
  /// In en, this message translates to:
  /// **'Range'**
  String get rangeColumnWord;

  /// No description provided for @kgColumnWord.
  ///
  /// In en, this message translates to:
  /// **'KG'**
  String get kgColumnWord;

  /// No description provided for @addSet.
  ///
  /// In en, this message translates to:
  /// **'Add a set'**
  String get addSet;

  /// No description provided for @addExercise.
  ///
  /// In en, this message translates to:
  /// **'Add an exercise'**
  String get addExercise;

  /// No description provided for @ownPlanNameHint.
  ///
  /// In en, this message translates to:
  /// **'Name your workout'**
  String get ownPlanNameHint;

  /// No description provided for @ownPlanEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Add the first exercise from the catalogue.'**
  String get ownPlanEmptyBody;

  /// No description provided for @saveWord.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get saveWord;

  /// No description provided for @savePlan.
  ///
  /// In en, this message translates to:
  /// **'Save plan'**
  String get savePlan;

  /// No description provided for @waterTitle.
  ///
  /// In en, this message translates to:
  /// **'Water'**
  String get waterTitle;

  /// No description provided for @waterCups.
  ///
  /// In en, this message translates to:
  /// **'cups of water'**
  String get waterCups;

  /// No description provided for @waterGoalReached.
  ///
  /// In en, this message translates to:
  /// **'goal reached'**
  String get waterGoalReached;

  /// No description provided for @waterSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save your water. Check your connection and tap again.'**
  String get waterSaveFailed;

  /// No description provided for @allExercises.
  ///
  /// In en, this message translates to:
  /// **'All exercises'**
  String get allExercises;

  /// No description provided for @seeAll.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get seeAll;

  /// No description provided for @bpUpperArms.
  ///
  /// In en, this message translates to:
  /// **'Upper arms'**
  String get bpUpperArms;

  /// No description provided for @bpLowerArms.
  ///
  /// In en, this message translates to:
  /// **'Lower arms'**
  String get bpLowerArms;

  /// No description provided for @bpCardio.
  ///
  /// In en, this message translates to:
  /// **'Cardio'**
  String get bpCardio;

  /// No description provided for @exerciseLibrary.
  ///
  /// In en, this message translates to:
  /// **'Exercise library'**
  String get exerciseLibrary;

  /// No description provided for @searchExercisesHint.
  ///
  /// In en, this message translates to:
  /// **'Search exercises...'**
  String get searchExercisesHint;

  /// No description provided for @filterFavourites.
  ///
  /// In en, this message translates to:
  /// **'Favourites'**
  String get filterFavourites;

  /// No description provided for @favouritesEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Nothing saved yet. Tap the star on an exercise to keep it here.'**
  String get favouritesEmptyBody;

  /// No description provided for @navLibrary.
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get navLibrary;

  /// No description provided for @pushDayNoSession.
  ///
  /// In en, this message translates to:
  /// **'No session today'**
  String get pushDayNoSession;

  /// No description provided for @pushDayNoSessionBody.
  ///
  /// In en, this message translates to:
  /// **'A rest day, or your coach has not scheduled one yet. It will show here as soon as he does.'**
  String get pushDayNoSessionBody;

  /// No description provided for @pushDayNoExercises.
  ///
  /// In en, this message translates to:
  /// **'The session is still empty'**
  String get pushDayNoExercises;

  /// No description provided for @pushDayNoExercisesBody.
  ///
  /// In en, this message translates to:
  /// **'Your coach made the session and has not put exercises in it yet. We do not show exercises that are not his.'**
  String get pushDayNoExercisesBody;

  /// No description provided for @targetsProtein.
  ///
  /// In en, this message translates to:
  /// **'Protein (g)'**
  String get targetsProtein;

  /// No description provided for @targetsApproveNew.
  ///
  /// In en, this message translates to:
  /// **'Approve a new version'**
  String get targetsApproveNew;

  /// No description provided for @targetsApproving.
  ///
  /// In en, this message translates to:
  /// **'Approving...'**
  String get targetsApproving;

  /// No description provided for @targetsNotApproved.
  ///
  /// In en, this message translates to:
  /// **'Not approved: {reason}'**
  String targetsNotApproved(Object reason);

  /// No description provided for @targetsMacroLine.
  ///
  /// In en, this message translates to:
  /// **'{kcal} kcal · {protein} g protein · {carb} g carbs · {fat} g fat'**
  String targetsMacroLine(Object carb, Object fat, Object kcal, Object protein);

  /// No description provided for @targetsCoachSets.
  ///
  /// In en, this message translates to:
  /// **'Your coach sets these numbers. You read them here.'**
  String get targetsCoachSets;

  /// No description provided for @targetsSetBy.
  ///
  /// In en, this message translates to:
  /// **'Set by {name}'**
  String targetsSetBy(Object name);

  /// No description provided for @targetsWaitingForCoach.
  ///
  /// In en, this message translates to:
  /// **'Your coach has not set your numbers yet.'**
  String get targetsWaitingForCoach;

  /// No description provided for @targetsNoCoach.
  ///
  /// In en, this message translates to:
  /// **'You have no coach, so the app\'s suggestion is yours to accept.'**
  String get targetsNoCoach;

  /// No description provided for @daySunFull.
  ///
  /// In en, this message translates to:
  /// **'Sunday'**
  String get daySunFull;

  /// No description provided for @dayMonFull.
  ///
  /// In en, this message translates to:
  /// **'Monday'**
  String get dayMonFull;

  /// No description provided for @dayTueFull.
  ///
  /// In en, this message translates to:
  /// **'Tuesday'**
  String get dayTueFull;

  /// No description provided for @dayWedFull.
  ///
  /// In en, this message translates to:
  /// **'Wednesday'**
  String get dayWedFull;

  /// No description provided for @dayThuFull.
  ///
  /// In en, this message translates to:
  /// **'Thursday'**
  String get dayThuFull;

  /// No description provided for @dayFriFull.
  ///
  /// In en, this message translates to:
  /// **'Friday'**
  String get dayFriFull;

  /// No description provided for @daySatFull.
  ///
  /// In en, this message translates to:
  /// **'Saturday'**
  String get daySatFull;

  /// No description provided for @profileTraining.
  ///
  /// In en, this message translates to:
  /// **'TRAINING'**
  String get profileTraining;

  /// No description provided for @profileAccount.
  ///
  /// In en, this message translates to:
  /// **'ACCOUNT'**
  String get profileAccount;

  /// No description provided for @profileTargets.
  ///
  /// In en, this message translates to:
  /// **'Targets'**
  String get profileTargets;

  /// No description provided for @profilePushDay.
  ///
  /// In en, this message translates to:
  /// **'Today\'s session'**
  String get profilePushDay;

  /// No description provided for @profileWorkoutPlan.
  ///
  /// In en, this message translates to:
  /// **'Workout plan'**
  String get profileWorkoutPlan;

  /// No description provided for @profileMeals.
  ///
  /// In en, this message translates to:
  /// **'Meals'**
  String get profileMeals;

  /// No description provided for @profileExerciseBrowse.
  ///
  /// In en, this message translates to:
  /// **'Exercises by muscle'**
  String get profileExerciseBrowse;

  /// No description provided for @profileCredits.
  ///
  /// In en, this message translates to:
  /// **'Photo credits'**
  String get profileCredits;

  /// No description provided for @profileMessageCoach.
  ///
  /// In en, this message translates to:
  /// **'Message your coach'**
  String get profileMessageCoach;

  /// No description provided for @profileMembership.
  ///
  /// In en, this message translates to:
  /// **'Membership'**
  String get profileMembership;

  /// No description provided for @profileNotifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get profileNotifications;

  /// No description provided for @profileDanger.
  ///
  /// In en, this message translates to:
  /// **'DANGER ZONE'**
  String get profileDanger;

  /// No description provided for @profileSignOutBody.
  ///
  /// In en, this message translates to:
  /// **'You will need your password to come back in.'**
  String get profileSignOutBody;

  /// No description provided for @profileFormCheck.
  ///
  /// In en, this message translates to:
  /// **'Form check'**
  String get profileFormCheck;

  /// No description provided for @profileMyInfo.
  ///
  /// In en, this message translates to:
  /// **'MY INFO'**
  String get profileMyInfo;

  /// No description provided for @profileMyInfoRow.
  ///
  /// In en, this message translates to:
  /// **'My details'**
  String get profileMyInfoRow;

  /// No description provided for @profileSupport.
  ///
  /// In en, this message translates to:
  /// **'SUPPORT AND LEGAL'**
  String get profileSupport;

  /// No description provided for @profileSupportFaq.
  ///
  /// In en, this message translates to:
  /// **'Support and questions'**
  String get profileSupportFaq;

  /// No description provided for @profileTerms.
  ///
  /// In en, this message translates to:
  /// **'Terms and conditions'**
  String get profileTerms;

  /// No description provided for @profilePrivacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get profilePrivacy;

  /// No description provided for @profileLicenses.
  ///
  /// In en, this message translates to:
  /// **'Legal licences'**
  String get profileLicenses;

  /// No description provided for @profileClearData.
  ///
  /// In en, this message translates to:
  /// **'Clear all data'**
  String get profileClearData;

  /// No description provided for @profileClearDataBody.
  ///
  /// In en, this message translates to:
  /// **'This device only'**
  String get profileClearDataBody;

  /// No description provided for @legalDraftBanner.
  ///
  /// In en, this message translates to:
  /// **'Draft - needs review before release'**
  String get legalDraftBanner;

  /// No description provided for @termsTitle.
  ///
  /// In en, this message translates to:
  /// **'Terms and conditions'**
  String get termsTitle;

  /// No description provided for @termsBody.
  ///
  /// In en, this message translates to:
  /// **'FIT CLUB connects you with your coach. He sets the training and the numbers; the app carries them to you.\nYour membership is paid to your coach or the gym. The app records the membership, it does not take the money.\nCalories and macros are the app\'s suggestion until your coach approves them.\nTraining is your responsibility: stop if something hurts, and the app is not a substitute for a doctor.\nRefunds are agreed with your coach, not handled by the app.'**
  String get termsBody;

  /// No description provided for @privacyTitle.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get privacyTitle;

  /// No description provided for @privacyBody.
  ///
  /// In en, this message translates to:
  /// **'We keep what you give us: your name, your phone, your questionnaire answers, and what you log in training and meals.\nYour data lives on the app\'s server, tied to your account. Your coach sees the part that belongs to your training.\nWe do not sell your data and we do not share it with anyone else.\nPhotos and clips you send for a form check are seen by your coach.\nYou can ask your coach or support to delete your account.'**
  String get privacyBody;

  /// No description provided for @supportTitle.
  ///
  /// In en, this message translates to:
  /// **'Support and questions'**
  String get supportTitle;

  /// No description provided for @supportCoachRow.
  ///
  /// In en, this message translates to:
  /// **'Message your coach'**
  String get supportCoachRow;

  /// No description provided for @faqRenewQ.
  ///
  /// In en, this message translates to:
  /// **'How does my membership renew?'**
  String get faqRenewQ;

  /// No description provided for @faqRenewA.
  ///
  /// In en, this message translates to:
  /// **'You renew from the memberships list. Payment is with your coach or the gym; the app only records the state.'**
  String get faqRenewA;

  /// No description provided for @faqCreditQ.
  ///
  /// In en, this message translates to:
  /// **'What is a credit?'**
  String get faqCreditQ;

  /// No description provided for @faqCreditA.
  ///
  /// In en, this message translates to:
  /// **'A credit is a session you hold with your coach. It shows on your membership.'**
  String get faqCreditA;

  /// No description provided for @faqLanguageQ.
  ///
  /// In en, this message translates to:
  /// **'Where do I change the language?'**
  String get faqLanguageQ;

  /// No description provided for @faqLanguageA.
  ///
  /// In en, this message translates to:
  /// **'In My details, under preferences. The choice is kept on this device.'**
  String get faqLanguageA;

  /// No description provided for @faqLibraryQ.
  ///
  /// In en, this message translates to:
  /// **'Something looks wrong in the exercise library'**
  String get faqLibraryQ;

  /// No description provided for @faqLibraryA.
  ///
  /// In en, this message translates to:
  /// **'Send your coach a message with the exercise\'s name and what is wrong with it.'**
  String get faqLibraryA;

  /// No description provided for @clearDataTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear this device\'s data'**
  String get clearDataTitle;

  /// No description provided for @profileDeleteAccount.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get profileDeleteAccount;

  /// No description provided for @profileDeleteAccountBody.
  ///
  /// In en, this message translates to:
  /// **'Permanent, and there is no undo'**
  String get profileDeleteAccountBody;

  /// No description provided for @deleteAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete your account'**
  String get deleteAccountTitle;

  /// No description provided for @deleteAccountBody.
  ///
  /// In en, this message translates to:
  /// **'Your account is deleted on the server and cannot be used to sign in again, and every device signed into it is signed out at once. Your name, number and data disappear from your coach and from every search. The email and the phone stay bound to the deleted account, so you cannot open a new one with the same address. There is no undo.'**
  String get deleteAccountBody;

  /// No description provided for @deleteAccountPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get deleteAccountPassword;

  /// No description provided for @deleteAccountPasswordNeeded.
  ///
  /// In en, this message translates to:
  /// **'Type your password so we know it is you.'**
  String get deleteAccountPasswordNeeded;

  /// No description provided for @deleteAccountConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get deleteAccountConfirm;

  /// No description provided for @deleteAccountWrongPassword.
  ///
  /// In en, this message translates to:
  /// **'That password is wrong. Nothing was deleted.'**
  String get deleteAccountWrongPassword;

  /// No description provided for @deleteAccountCoachClients.
  ///
  /// In en, this message translates to:
  /// **'You still have clients on an active subscription. Ask the admin to move them to another coach, then delete your account.'**
  String get deleteAccountCoachClients;

  /// No description provided for @deleteAccountAlready.
  ///
  /// In en, this message translates to:
  /// **'This account is already deleted.'**
  String get deleteAccountAlready;

  /// No description provided for @deleteAccountFailed.
  ///
  /// In en, this message translates to:
  /// **'The account could not be deleted just now. Try again in a moment.'**
  String get deleteAccountFailed;

  /// No description provided for @clearDataBody.
  ///
  /// In en, this message translates to:
  /// **'This clears from this device: your session, so you are signed out; the language you chose; and any cached data. Nothing on the server is deleted: your workouts, meals, targets and membership stay exactly as they are.'**
  String get clearDataBody;

  /// No description provided for @clearDataConfirm.
  ///
  /// In en, this message translates to:
  /// **'Clear this device'**
  String get clearDataConfirm;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @contentNotPublished.
  ///
  /// In en, this message translates to:
  /// **'This page has not been published yet.'**
  String get contentNotPublished;

  /// No description provided for @restMinus.
  ///
  /// In en, this message translates to:
  /// **'−15'**
  String get restMinus;

  /// No description provided for @restPlus.
  ///
  /// In en, this message translates to:
  /// **'+15'**
  String get restPlus;

  /// No description provided for @restPick.
  ///
  /// In en, this message translates to:
  /// **'Pick the rest length'**
  String get restPick;

  /// No description provided for @restFinished.
  ///
  /// In en, this message translates to:
  /// **'Rest is over'**
  String get restFinished;

  /// No description provided for @chatSendingClip.
  ///
  /// In en, this message translates to:
  /// **'Sending clip…'**
  String get chatSendingClip;

  /// No description provided for @chatDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete message'**
  String get chatDeleteTitle;

  /// No description provided for @chatDeleteForMe.
  ///
  /// In en, this message translates to:
  /// **'Delete for me'**
  String get chatDeleteForMe;

  /// No description provided for @chatDeleteForEveryone.
  ///
  /// In en, this message translates to:
  /// **'Delete for both'**
  String get chatDeleteForEveryone;

  /// No description provided for @chatDeleted.
  ///
  /// In en, this message translates to:
  /// **'This message was deleted'**
  String get chatDeleted;

  /// No description provided for @chatCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get chatCancel;

  /// No description provided for @addToSession.
  ///
  /// In en, this message translates to:
  /// **'Add to a session'**
  String get addToSession;

  /// No description provided for @weeklyScheduleTitle.
  ///
  /// In en, this message translates to:
  /// **'Weekly schedule'**
  String get weeklyScheduleTitle;

  /// No description provided for @chatRecordVoice.
  ///
  /// In en, this message translates to:
  /// **'Record a voice note'**
  String get chatRecordVoice;

  /// No description provided for @chatMicDenied.
  ///
  /// In en, this message translates to:
  /// **'The microphone is not allowed. Allow it in the phone settings and try again.'**
  String get chatMicDenied;

  /// No description provided for @chatVoiceFailed.
  ///
  /// In en, this message translates to:
  /// **'The voice note was not sent. Check the connection and try again.'**
  String get chatVoiceFailed;

  /// No description provided for @chatRecording.
  ///
  /// In en, this message translates to:
  /// **'Recording…'**
  String get chatRecording;

  /// No description provided for @chatRecordingFull.
  ///
  /// In en, this message translates to:
  /// **'That is the limit, sending it…'**
  String get chatRecordingFull;

  /// No description provided for @chatVoiceNote.
  ///
  /// In en, this message translates to:
  /// **'Voice note'**
  String get chatVoiceNote;

  /// No description provided for @chatVoiceUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This note will not play.'**
  String get chatVoiceUnavailable;

  /// No description provided for @pasteCode.
  ///
  /// In en, this message translates to:
  /// **'Paste the code'**
  String get pasteCode;

  /// No description provided for @resetCodeTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter the code'**
  String get resetCodeTitle;

  /// No description provided for @resetCodeBody.
  ///
  /// In en, this message translates to:
  /// **'We sent a six-digit code to your email. Type it or paste it here.'**
  String get resetCodeBody;

  /// No description provided for @codeContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get codeContinue;

  /// No description provided for @passwordRule.
  ///
  /// In en, this message translates to:
  /// **'At least 8 characters'**
  String get passwordRule;

  /// No description provided for @passwordsDontMatch.
  ///
  /// In en, this message translates to:
  /// **'The two passwords do not match.'**
  String get passwordsDontMatch;

  /// No description provided for @resetSavePassword.
  ///
  /// In en, this message translates to:
  /// **'Save the password'**
  String get resetSavePassword;

  /// No description provided for @resetChanged.
  ///
  /// In en, this message translates to:
  /// **'Password changed. Sign in with the new one.'**
  String get resetChanged;

  /// No description provided for @resetChangedTitle.
  ///
  /// In en, this message translates to:
  /// **'Password changed'**
  String get resetChangedTitle;

  /// No description provided for @restFinishedTitle.
  ///
  /// In en, this message translates to:
  /// **'Rest finished'**
  String get restFinishedTitle;

  /// No description provided for @restFinishedBody.
  ///
  /// In en, this message translates to:
  /// **'Next set when you are ready.'**
  String get restFinishedBody;

  /// No description provided for @mealCaloriesInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter the calories as a number, or leave the box empty.'**
  String get mealCaloriesInvalid;

  /// No description provided for @clientPlansTitle.
  ///
  /// In en, this message translates to:
  /// **'Memberships'**
  String get clientPlansTitle;

  /// No description provided for @clientPlansHeading.
  ///
  /// In en, this message translates to:
  /// **'Choose your plan'**
  String get clientPlansHeading;

  /// No description provided for @clientPlansSubtitle.
  ///
  /// In en, this message translates to:
  /// **'No coach holds your account, so your membership is with the club itself. The prices below are the ones the admin set.'**
  String get clientPlansSubtitle;

  /// No description provided for @clientPlansEmpty.
  ///
  /// In en, this message translates to:
  /// **'The admin has not added any plans yet. Check back later.'**
  String get clientPlansEmpty;

  /// No description provided for @clientPlansSubscribe.
  ///
  /// In en, this message translates to:
  /// **'Subscribe to the chosen plan'**
  String get clientPlansSubscribe;

  /// No description provided for @clientPlansTrialEnded.
  ///
  /// In en, this message translates to:
  /// **'Your free trial has ended. Choose a plan to carry on.'**
  String get clientPlansTrialEnded;

  /// No description provided for @paymentSendTo.
  ///
  /// In en, this message translates to:
  /// **'Send the money to any of these'**
  String get paymentSendTo;

  /// No description provided for @paymentSendToHint.
  ///
  /// In en, this message translates to:
  /// **'After the transfer, upload the receipt below so the subscription is confirmed.'**
  String get paymentSendToHint;

  /// No description provided for @foodCatAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get foodCatAll;

  /// No description provided for @foodCatChicken.
  ///
  /// In en, this message translates to:
  /// **'Chicken'**
  String get foodCatChicken;

  /// No description provided for @foodCatMeat.
  ///
  /// In en, this message translates to:
  /// **'Meat'**
  String get foodCatMeat;

  /// No description provided for @foodCatFish.
  ///
  /// In en, this message translates to:
  /// **'Fish'**
  String get foodCatFish;

  /// No description provided for @foodCatEggs.
  ///
  /// In en, this message translates to:
  /// **'Eggs'**
  String get foodCatEggs;

  /// No description provided for @foodCatDairy.
  ///
  /// In en, this message translates to:
  /// **'Dairy'**
  String get foodCatDairy;

  /// No description provided for @foodCatGrains.
  ///
  /// In en, this message translates to:
  /// **'Grains'**
  String get foodCatGrains;

  /// No description provided for @foodCatVegetables.
  ///
  /// In en, this message translates to:
  /// **'Vegetables'**
  String get foodCatVegetables;

  /// No description provided for @foodCatFruits.
  ///
  /// In en, this message translates to:
  /// **'Fruits'**
  String get foodCatFruits;

  /// No description provided for @foodCatNuts.
  ///
  /// In en, this message translates to:
  /// **'Nuts'**
  String get foodCatNuts;

  /// No description provided for @foodCatLegumes.
  ///
  /// In en, this message translates to:
  /// **'Legumes'**
  String get foodCatLegumes;

  /// No description provided for @programsTitle.
  ///
  /// In en, this message translates to:
  /// **'Programs'**
  String get programsTitle;

  /// No description provided for @programsExplore.
  ///
  /// In en, this message translates to:
  /// **'Explore'**
  String get programsExplore;

  /// No description provided for @programsFilter.
  ///
  /// In en, this message translates to:
  /// **'Filter'**
  String get programsFilter;

  /// No description provided for @programsFilterClear.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get programsFilterClear;

  /// No description provided for @programsFilterShow.
  ///
  /// In en, this message translates to:
  /// **'Show {count} results'**
  String programsFilterShow(Object count);

  /// No description provided for @programsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No programs match that filter.'**
  String get programsEmpty;

  /// No description provided for @programsStart.
  ///
  /// In en, this message translates to:
  /// **'Pick a ready-made program'**
  String get programsStart;

  /// No description provided for @programLevelBeginner.
  ///
  /// In en, this message translates to:
  /// **'Beginner'**
  String get programLevelBeginner;

  /// No description provided for @programLevelIntermediate.
  ///
  /// In en, this message translates to:
  /// **'Intermediate'**
  String get programLevelIntermediate;

  /// No description provided for @programLevelAdvanced.
  ///
  /// In en, this message translates to:
  /// **'Advanced'**
  String get programLevelAdvanced;

  /// No description provided for @programKitGym.
  ///
  /// In en, this message translates to:
  /// **'Gym'**
  String get programKitGym;

  /// No description provided for @programKitDumbbell.
  ///
  /// In en, this message translates to:
  /// **'Dumbbells'**
  String get programKitDumbbell;

  /// No description provided for @programKitNone.
  ///
  /// In en, this message translates to:
  /// **'Equipment-free'**
  String get programKitNone;

  /// No description provided for @programRoutines.
  ///
  /// In en, this message translates to:
  /// **'{count} routines'**
  String programRoutines(Object count);

  /// No description provided for @programsLevel.
  ///
  /// In en, this message translates to:
  /// **'Level'**
  String get programsLevel;

  /// No description provided for @programsEquipment.
  ///
  /// In en, this message translates to:
  /// **'Equipment'**
  String get programsEquipment;

  /// No description provided for @formCheckAnalyse.
  ///
  /// In en, this message translates to:
  /// **'Analyse my form'**
  String get formCheckAnalyse;

  /// No description provided for @formCheckAnalysing.
  ///
  /// In en, this message translates to:
  /// **'Analysing...'**
  String get formCheckAnalysing;

  /// No description provided for @formCheckAnalysisNeedsClip.
  ///
  /// In en, this message translates to:
  /// **'Pick a clip first.'**
  String get formCheckAnalysisNeedsClip;

  /// No description provided for @formCheckAnalysisFailed.
  ///
  /// In en, this message translates to:
  /// **'The analysis did not run.'**
  String get formCheckAnalysisFailed;

  /// No description provided for @formCheckAnalysisTitle.
  ///
  /// In en, this message translates to:
  /// **'Movement analysis'**
  String get formCheckAnalysisTitle;

  /// No description provided for @formCheckAnalysisOnPhone.
  ///
  /// In en, this message translates to:
  /// **'On this phone'**
  String get formCheckAnalysisOnPhone;

  /// No description provided for @formCheckMistakes.
  ///
  /// In en, this message translates to:
  /// **'Mistakes'**
  String get formCheckMistakes;

  /// No description provided for @formCheckGood.
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get formCheckGood;

  /// No description provided for @formCheckWhatToFix.
  ///
  /// In en, this message translates to:
  /// **'What to fix'**
  String get formCheckWhatToFix;

  /// No description provided for @formCheckGeneralNotes.
  ///
  /// In en, this message translates to:
  /// **'General notes on the movement'**
  String get formCheckGeneralNotes;

  /// No description provided for @formCheckNoReps.
  ///
  /// In en, this message translates to:
  /// **'No complete repetition was counted in this clip.'**
  String get formCheckNoReps;

  /// No description provided for @formCheckNoFindings.
  ///
  /// In en, this message translates to:
  /// **'Nothing here needs correcting.'**
  String get formCheckNoFindings;

  /// No description provided for @formCheckAnalysisCancel.
  ///
  /// In en, this message translates to:
  /// **'Stop the analysis'**
  String get formCheckAnalysisCancel;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
