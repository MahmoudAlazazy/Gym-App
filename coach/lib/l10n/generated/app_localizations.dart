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
  /// **'FIT CLUB Coach'**
  String get appTitle;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navClients.
  ///
  /// In en, this message translates to:
  /// **'Clients'**
  String get navClients;

  /// No description provided for @navMeals.
  ///
  /// In en, this message translates to:
  /// **'Meals'**
  String get navMeals;

  /// No description provided for @navChat.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get navChat;

  /// No description provided for @navProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get navProfile;

  /// No description provided for @signInTitle.
  ///
  /// In en, this message translates to:
  /// **'Coach sign-in'**
  String get signInTitle;

  /// No description provided for @signInSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in with your coach account.'**
  String get signInSubtitle;

  /// No description provided for @emailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get emailLabel;

  /// No description provided for @passwordLabel.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get passwordLabel;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signIn;

  /// No description provided for @signingIn.
  ///
  /// In en, this message translates to:
  /// **'Signing in…'**
  String get signingIn;

  /// No description provided for @signInFailed.
  ///
  /// In en, this message translates to:
  /// **'Sign-in failed. Check the email and the password.'**
  String get signInFailed;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @notCoachTitle.
  ///
  /// In en, this message translates to:
  /// **'This is not a coach account'**
  String get notCoachTitle;

  /// No description provided for @notCoachBody.
  ///
  /// In en, this message translates to:
  /// **'The coach app opens for a coach account only. Sign in with the account you coach with.'**
  String get notCoachBody;

  /// No description provided for @backToSignIn.
  ///
  /// In en, this message translates to:
  /// **'Back to sign-in'**
  String get backToSignIn;

  /// No description provided for @demoBadge.
  ///
  /// In en, this message translates to:
  /// **'DEMO'**
  String get demoBadge;

  /// No description provided for @demoNote.
  ///
  /// In en, this message translates to:
  /// **'No backend is connected: these are sample rows and nothing is saved.'**
  String get demoNote;

  /// No description provided for @loadErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load'**
  String get loadErrorTitle;

  /// No description provided for @loadErrorBody.
  ///
  /// In en, this message translates to:
  /// **'The read did not come back. Try again.'**
  String get loadErrorBody;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retry;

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

  /// No description provided for @commonDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get commonDelete;

  /// No description provided for @commonAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get commonAdd;

  /// No description provided for @commonClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get commonClose;

  /// No description provided for @commonDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get commonDone;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @tomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get tomorrow;

  /// No description provided for @yesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get yesterday;

  /// No description provided for @homeTitle.
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get homeTitle;

  /// No description provided for @homeGreeting.
  ///
  /// In en, this message translates to:
  /// **'Welcome, {name}'**
  String homeGreeting(String name);

  /// No description provided for @statClients.
  ///
  /// In en, this message translates to:
  /// **'Active clients'**
  String get statClients;

  /// No description provided for @statToday.
  ///
  /// In en, this message translates to:
  /// **'Sessions today'**
  String get statToday;

  /// No description provided for @statUnread.
  ///
  /// In en, this message translates to:
  /// **'Unread messages'**
  String get statUnread;

  /// No description provided for @statMeals.
  ///
  /// In en, this message translates to:
  /// **'Meals in the library'**
  String get statMeals;

  /// No description provided for @todaySessions.
  ///
  /// In en, this message translates to:
  /// **'Today\'s sessions'**
  String get todaySessions;

  /// No description provided for @todayEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing is scheduled for today.'**
  String get todayEmpty;

  /// No description provided for @quickActions.
  ///
  /// In en, this message translates to:
  /// **'Shortcuts'**
  String get quickActions;

  /// No description provided for @quickAssign.
  ///
  /// In en, this message translates to:
  /// **'Assign a session'**
  String get quickAssign;

  /// No description provided for @quickProgram.
  ///
  /// In en, this message translates to:
  /// **'New program'**
  String get quickProgram;

  /// No description provided for @quickMeal.
  ///
  /// In en, this message translates to:
  /// **'New meal'**
  String get quickMeal;

  /// No description provided for @quickChat.
  ///
  /// In en, this message translates to:
  /// **'Open chat'**
  String get quickChat;

  /// No description provided for @nextUp.
  ///
  /// In en, this message translates to:
  /// **'Next up'**
  String get nextUp;

  /// No description provided for @clientsTitle.
  ///
  /// In en, this message translates to:
  /// **'Clients'**
  String get clientsTitle;

  /// No description provided for @clientsSearch.
  ///
  /// In en, this message translates to:
  /// **'Search a client'**
  String get clientsSearch;

  /// No description provided for @clientsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No client has an active subscription yet. This fills in when someone subscribes to you.'**
  String get clientsEmpty;

  /// No description provided for @noSearchResults.
  ///
  /// In en, this message translates to:
  /// **'Nothing matches that.'**
  String get noSearchResults;

  /// No description provided for @sessionsThisWeek.
  ///
  /// In en, this message translates to:
  /// **'Sessions this week'**
  String get sessionsThisWeek;

  /// No description provided for @weekOfProgram.
  ///
  /// In en, this message translates to:
  /// **'Week {week} of {weeks}'**
  String weekOfProgram(int week, int weeks);

  /// No description provided for @noProgramYet.
  ///
  /// In en, this message translates to:
  /// **'No program assigned yet'**
  String get noProgramYet;

  /// No description provided for @clientNoName.
  ///
  /// In en, this message translates to:
  /// **'No name'**
  String get clientNoName;

  /// No description provided for @clientDetailTitle.
  ///
  /// In en, this message translates to:
  /// **'Client'**
  String get clientDetailTitle;

  /// No description provided for @fromQuestionnaire.
  ///
  /// In en, this message translates to:
  /// **'From the questionnaire'**
  String get fromQuestionnaire;

  /// No description provided for @injuriesMedical.
  ///
  /// In en, this message translates to:
  /// **'Injuries and medical'**
  String get injuriesMedical;

  /// No description provided for @nothingReported.
  ///
  /// In en, this message translates to:
  /// **'Nothing reported.'**
  String get nothingReported;

  /// No description provided for @currentProgram.
  ///
  /// In en, this message translates to:
  /// **'Current program'**
  String get currentProgram;

  /// No description provided for @upcomingSessions.
  ///
  /// In en, this message translates to:
  /// **'Upcoming sessions'**
  String get upcomingSessions;

  /// No description provided for @noUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Nothing scheduled ahead.'**
  String get noUpcoming;

  /// No description provided for @recentMeals.
  ///
  /// In en, this message translates to:
  /// **'Meal check-ins'**
  String get recentMeals;

  /// No description provided for @noMealsYet.
  ///
  /// In en, this message translates to:
  /// **'No meal check-ins yet.'**
  String get noMealsYet;

  /// No description provided for @assignSession.
  ///
  /// In en, this message translates to:
  /// **'Assign a session'**
  String get assignSession;

  /// No description provided for @openChat.
  ///
  /// In en, this message translates to:
  /// **'Open chat'**
  String get openChat;

  /// No description provided for @noAnswersYet.
  ///
  /// In en, this message translates to:
  /// **'He has not filled the questionnaire yet, so there is nothing to build a plan from.'**
  String get noAnswersYet;

  /// No description provided for @answersDraft.
  ///
  /// In en, this message translates to:
  /// **'He has not finished the questionnaire yet.'**
  String get answersDraft;

  /// No description provided for @goal.
  ///
  /// In en, this message translates to:
  /// **'Goal'**
  String get goal;

  /// No description provided for @level.
  ///
  /// In en, this message translates to:
  /// **'Level'**
  String get level;

  /// No description provided for @daysPerWeek.
  ///
  /// In en, this message translates to:
  /// **'Days per week'**
  String get daysPerWeek;

  /// No description provided for @place.
  ///
  /// In en, this message translates to:
  /// **'Trains at'**
  String get place;

  /// No description provided for @weightKg.
  ///
  /// In en, this message translates to:
  /// **'Weight'**
  String get weightKg;

  /// No description provided for @heightCm.
  ///
  /// In en, this message translates to:
  /// **'Height'**
  String get heightCm;

  /// No description provided for @age.
  ///
  /// In en, this message translates to:
  /// **'Age'**
  String get age;

  /// No description provided for @preferredTime.
  ///
  /// In en, this message translates to:
  /// **'Preferred time'**
  String get preferredTime;

  /// No description provided for @notAnswered.
  ///
  /// In en, this message translates to:
  /// **'Not answered'**
  String get notAnswered;

  /// No description provided for @kgUnit.
  ///
  /// In en, this message translates to:
  /// **'{value} kg'**
  String kgUnit(String value);

  /// No description provided for @cmUnit.
  ///
  /// In en, this message translates to:
  /// **'{value} cm'**
  String cmUnit(String value);

  /// No description provided for @goalLoseWeight.
  ///
  /// In en, this message translates to:
  /// **'Lose weight'**
  String get goalLoseWeight;

  /// No description provided for @goalBuildMuscle.
  ///
  /// In en, this message translates to:
  /// **'Build muscle'**
  String get goalBuildMuscle;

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

  /// No description provided for @levelBeginner.
  ///
  /// In en, this message translates to:
  /// **'Beginner'**
  String get levelBeginner;

  /// No description provided for @levelIntermediate.
  ///
  /// In en, this message translates to:
  /// **'Intermediate'**
  String get levelIntermediate;

  /// No description provided for @levelAdvanced.
  ///
  /// In en, this message translates to:
  /// **'Advanced'**
  String get levelAdvanced;

  /// No description provided for @placeGym.
  ///
  /// In en, this message translates to:
  /// **'At the gym'**
  String get placeGym;

  /// No description provided for @placeHome.
  ///
  /// In en, this message translates to:
  /// **'At home'**
  String get placeHome;

  /// No description provided for @timeMorning.
  ///
  /// In en, this message translates to:
  /// **'Morning'**
  String get timeMorning;

  /// No description provided for @timeAfternoon.
  ///
  /// In en, this message translates to:
  /// **'Afternoon'**
  String get timeAfternoon;

  /// No description provided for @timeEvening.
  ///
  /// In en, this message translates to:
  /// **'Evening'**
  String get timeEvening;

  /// No description provided for @planLabel.
  ///
  /// In en, this message translates to:
  /// **'Plan'**
  String get planLabel;

  /// No description provided for @phoneLabel.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get phoneLabel;

  /// No description provided for @joinedOn.
  ///
  /// In en, this message translates to:
  /// **'Joined {when}'**
  String joinedOn(String when);

  /// No description provided for @lastTrained.
  ///
  /// In en, this message translates to:
  /// **'Last session {when}'**
  String lastTrained(String when);

  /// No description provided for @programsTitle.
  ///
  /// In en, this message translates to:
  /// **'Programs'**
  String get programsTitle;

  /// No description provided for @newProgram.
  ///
  /// In en, this message translates to:
  /// **'New program'**
  String get newProgram;

  /// No description provided for @programName.
  ///
  /// In en, this message translates to:
  /// **'Program name'**
  String get programName;

  /// No description provided for @weeksLabel.
  ///
  /// In en, this message translates to:
  /// **'Weeks'**
  String get weeksLabel;

  /// No description provided for @notesLabel.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get notesLabel;

  /// No description provided for @programDays.
  ///
  /// In en, this message translates to:
  /// **'Days'**
  String get programDays;

  /// No description provided for @weekWord.
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get weekWord;

  /// No description provided for @weekLabel.
  ///
  /// In en, this message translates to:
  /// **'Week {n}'**
  String weekLabel(int n);

  /// No description provided for @restDay.
  ///
  /// In en, this message translates to:
  /// **'Rest'**
  String get restDay;

  /// No description provided for @pickSession.
  ///
  /// In en, this message translates to:
  /// **'Pick a session'**
  String get pickSession;

  /// No description provided for @makeRest.
  ///
  /// In en, this message translates to:
  /// **'Make it a rest day'**
  String get makeRest;

  /// No description provided for @programSaved.
  ///
  /// In en, this message translates to:
  /// **'Program saved'**
  String get programSaved;

  /// No description provided for @saveFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save'**
  String get saveFailed;

  /// No description provided for @programsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No programs yet. Build one and it shows here.'**
  String get programsEmpty;

  /// No description provided for @deleteProgram.
  ///
  /// In en, this message translates to:
  /// **'Delete program'**
  String get deleteProgram;

  /// No description provided for @confirmDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this?'**
  String get confirmDeleteTitle;

  /// No description provided for @confirmDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'It is removed for good.'**
  String get confirmDeleteBody;

  /// No description provided for @assignedClients.
  ///
  /// In en, this message translates to:
  /// **'Assigned to {count}'**
  String assignedClients(int count);

  /// No description provided for @programDaysCount.
  ///
  /// In en, this message translates to:
  /// **'{count} training days'**
  String programDaysCount(int count);

  /// No description provided for @programTitleRequired.
  ///
  /// In en, this message translates to:
  /// **'Give the program a name first.'**
  String get programTitleRequired;

  /// No description provided for @daysUnset.
  ///
  /// In en, this message translates to:
  /// **'No days set yet.'**
  String get daysUnset;

  /// No description provided for @editProgram.
  ///
  /// In en, this message translates to:
  /// **'Edit program'**
  String get editProgram;

  /// No description provided for @sessionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Sessions'**
  String get sessionsTitle;

  /// No description provided for @newSession.
  ///
  /// In en, this message translates to:
  /// **'New session'**
  String get newSession;

  /// No description provided for @sessionName.
  ///
  /// In en, this message translates to:
  /// **'Session name'**
  String get sessionName;

  /// No description provided for @descriptionLabel.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get descriptionLabel;

  /// No description provided for @minutesLabel.
  ///
  /// In en, this message translates to:
  /// **'Minutes'**
  String get minutesLabel;

  /// No description provided for @exercisesTitle.
  ///
  /// In en, this message translates to:
  /// **'Exercises'**
  String get exercisesTitle;

  /// No description provided for @addExercise.
  ///
  /// In en, this message translates to:
  /// **'Add an exercise'**
  String get addExercise;

  /// No description provided for @exerciseName.
  ///
  /// In en, this message translates to:
  /// **'Exercise name'**
  String get exerciseName;

  /// No description provided for @setsLabel.
  ///
  /// In en, this message translates to:
  /// **'Sets'**
  String get setsLabel;

  /// No description provided for @repsLabel.
  ///
  /// In en, this message translates to:
  /// **'Reps'**
  String get repsLabel;

  /// No description provided for @restSeconds.
  ///
  /// In en, this message translates to:
  /// **'Rest (seconds)'**
  String get restSeconds;

  /// No description provided for @noExercisesYet.
  ///
  /// In en, this message translates to:
  /// **'No exercises yet.'**
  String get noExercisesYet;

  /// No description provided for @sessionSaved.
  ///
  /// In en, this message translates to:
  /// **'Session saved'**
  String get sessionSaved;

  /// No description provided for @sessionsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No sessions yet. Build one and it shows here.'**
  String get sessionsEmpty;

  /// No description provided for @exerciseCount.
  ///
  /// In en, this message translates to:
  /// **'{count} exercises'**
  String exerciseCount(int count);

  /// No description provided for @setsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} sets'**
  String setsCount(int count);

  /// No description provided for @deleteSession.
  ///
  /// In en, this message translates to:
  /// **'Delete session'**
  String get deleteSession;

  /// No description provided for @sessionTitleRequired.
  ///
  /// In en, this message translates to:
  /// **'Give the session a name first.'**
  String get sessionTitleRequired;

  /// No description provided for @exerciseRequired.
  ///
  /// In en, this message translates to:
  /// **'Add at least one exercise.'**
  String get exerciseRequired;

  /// No description provided for @editSession.
  ///
  /// In en, this message translates to:
  /// **'Edit session'**
  String get editSession;

  /// No description provided for @assignmentsThisWeek.
  ///
  /// In en, this message translates to:
  /// **'{count} this week'**
  String assignmentsThisWeek(int count);

  /// No description provided for @assignTitle.
  ///
  /// In en, this message translates to:
  /// **'Assign to a client'**
  String get assignTitle;

  /// No description provided for @pickClient.
  ///
  /// In en, this message translates to:
  /// **'Pick a client'**
  String get pickClient;

  /// No description provided for @pickDate.
  ///
  /// In en, this message translates to:
  /// **'Pick a date'**
  String get pickDate;

  /// No description provided for @assignDone.
  ///
  /// In en, this message translates to:
  /// **'Assigned to the client'**
  String get assignDone;

  /// No description provided for @assignFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t assign it'**
  String get assignFailed;

  /// No description provided for @noSessionsToAssign.
  ///
  /// In en, this message translates to:
  /// **'Build a session first, then assign it.'**
  String get noSessionsToAssign;

  /// No description provided for @noClientsToAssign.
  ///
  /// In en, this message translates to:
  /// **'You have no active clients yet.'**
  String get noClientsToAssign;

  /// No description provided for @assign.
  ///
  /// In en, this message translates to:
  /// **'Assign'**
  String get assign;

  /// No description provided for @mealsTitle.
  ///
  /// In en, this message translates to:
  /// **'Meal library'**
  String get mealsTitle;

  /// No description provided for @mealsSearch.
  ///
  /// In en, this message translates to:
  /// **'Search your library'**
  String get mealsSearch;

  /// No description provided for @newMeal.
  ///
  /// In en, this message translates to:
  /// **'New meal'**
  String get newMeal;

  /// No description provided for @nameAr.
  ///
  /// In en, this message translates to:
  /// **'Arabic name'**
  String get nameAr;

  /// No description provided for @nameEn.
  ///
  /// In en, this message translates to:
  /// **'English name'**
  String get nameEn;

  /// No description provided for @kcalLabel.
  ///
  /// In en, this message translates to:
  /// **'Calories (kcal)'**
  String get kcalLabel;

  /// No description provided for @proteinLabel.
  ///
  /// In en, this message translates to:
  /// **'Protein (g)'**
  String get proteinLabel;

  /// No description provided for @carbsLabel.
  ///
  /// In en, this message translates to:
  /// **'Carbs (g)'**
  String get carbsLabel;

  /// No description provided for @fatLabel.
  ///
  /// In en, this message translates to:
  /// **'Fat (g)'**
  String get fatLabel;

  /// No description provided for @addPhoto.
  ///
  /// In en, this message translates to:
  /// **'Add a photo'**
  String get addPhoto;

  /// No description provided for @changePhoto.
  ///
  /// In en, this message translates to:
  /// **'Change the photo'**
  String get changePhoto;

  /// No description provided for @barcodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Barcode'**
  String get barcodeLabel;

  /// No description provided for @barcodeLookup.
  ///
  /// In en, this message translates to:
  /// **'Look up'**
  String get barcodeLookup;

  /// No description provided for @barcodeNotFound.
  ///
  /// In en, this message translates to:
  /// **'No product with this barcode.'**
  String get barcodeNotFound;

  /// No description provided for @barcodeFailed.
  ///
  /// In en, this message translates to:
  /// **'The lookup failed. Try again.'**
  String get barcodeFailed;

  /// No description provided for @fromCatalogue.
  ///
  /// In en, this message translates to:
  /// **'From the food catalogue'**
  String get fromCatalogue;

  /// No description provided for @catalogueTitle.
  ///
  /// In en, this message translates to:
  /// **'Food catalogue'**
  String get catalogueTitle;

  /// No description provided for @catalogueSearch.
  ///
  /// In en, this message translates to:
  /// **'Search the catalogue'**
  String get catalogueSearch;

  /// No description provided for @catalogueEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing matches that.'**
  String get catalogueEmpty;

  /// No description provided for @mealSaved.
  ///
  /// In en, this message translates to:
  /// **'Meal saved'**
  String get mealSaved;

  /// No description provided for @mealsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Your library is empty. Add the first meal.'**
  String get mealsEmpty;

  /// No description provided for @per100g.
  ///
  /// In en, this message translates to:
  /// **'per 100 g'**
  String get per100g;

  /// No description provided for @mealNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Give the meal a name first.'**
  String get mealNameRequired;

  /// No description provided for @kcalRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter the calories.'**
  String get kcalRequired;

  /// No description provided for @numbersInvalid.
  ///
  /// In en, this message translates to:
  /// **'One of the numbers is not a number.'**
  String get numbersInvalid;

  /// No description provided for @photoFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t upload the photo.'**
  String get photoFailed;

  /// No description provided for @dataCredits.
  ///
  /// In en, this message translates to:
  /// **'Food data: USDA FoodData Central (CC0) and Open Food Facts (ODbL).'**
  String get dataCredits;

  /// No description provided for @kcalValue.
  ///
  /// In en, this message translates to:
  /// **'{value} kcal'**
  String kcalValue(String value);

  /// No description provided for @macroLine.
  ///
  /// In en, this message translates to:
  /// **'P {protein} · C {carbs} · F {fat}'**
  String macroLine(String protein, String carbs, String fat);

  /// No description provided for @pickPhotoFirst.
  ///
  /// In en, this message translates to:
  /// **'Add a photo of the meal.'**
  String get pickPhotoFirst;

  /// No description provided for @editMeal.
  ///
  /// In en, this message translates to:
  /// **'Edit meal'**
  String get editMeal;

  /// No description provided for @chatTitle.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get chatTitle;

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
  /// **'The message did not send.'**
  String get chatFailed;

  /// No description provided for @chatEmptyThread.
  ///
  /// In en, this message translates to:
  /// **'No messages yet. Say the first word.'**
  String get chatEmptyThread;

  /// No description provided for @conversationsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No conversations yet. A thread opens when a client subscribes to you.'**
  String get conversationsEmpty;

  /// No description provided for @chatNotLive.
  ///
  /// In en, this message translates to:
  /// **'Not live · last read {time}'**
  String chatNotLive(String time);

  /// No description provided for @readReceipt.
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get readReceipt;

  /// No description provided for @unreadCount.
  ///
  /// In en, this message translates to:
  /// **'{count} new'**
  String unreadCount(int count);

  /// No description provided for @noMessagesYet.
  ///
  /// In en, this message translates to:
  /// **'No messages yet'**
  String get noMessagesYet;

  /// No description provided for @youPrefix.
  ///
  /// In en, this message translates to:
  /// **'You: '**
  String get youPrefix;

  /// No description provided for @chatWith.
  ///
  /// In en, this message translates to:
  /// **'Chat with {name}'**
  String chatWith(String name);

  /// No description provided for @profileTitle.
  ///
  /// In en, this message translates to:
  /// **'My account'**
  String get profileTitle;

  /// No description provided for @coachRole.
  ///
  /// In en, this message translates to:
  /// **'Coach'**
  String get coachRole;

  /// No description provided for @headlineLabel.
  ///
  /// In en, this message translates to:
  /// **'Headline'**
  String get headlineLabel;

  /// No description provided for @bioLabel.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get bioLabel;

  /// No description provided for @specialtyLabel.
  ///
  /// In en, this message translates to:
  /// **'Specialty'**
  String get specialtyLabel;

  /// No description provided for @cityLabel.
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get cityLabel;

  /// No description provided for @yearsLabel.
  ///
  /// In en, this message translates to:
  /// **'Years of experience'**
  String get yearsLabel;

  /// No description provided for @ratingLabel.
  ///
  /// In en, this message translates to:
  /// **'Rating'**
  String get ratingLabel;

  /// No description provided for @profileSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get profileSaved;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @languageArabic.
  ///
  /// In en, this message translates to:
  /// **'العربية'**
  String get languageArabic;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @accountSection.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get accountSection;

  /// No description provided for @publicSection.
  ///
  /// In en, this message translates to:
  /// **'Public coach profile'**
  String get publicSection;

  /// No description provided for @signOutConfirm.
  ///
  /// In en, this message translates to:
  /// **'Sign out?'**
  String get signOutConfirm;

  /// No description provided for @yearsUnit.
  ///
  /// In en, this message translates to:
  /// **'{count} years'**
  String yearsUnit(int count);

  /// No description provided for @clientsCountLabel.
  ///
  /// In en, this message translates to:
  /// **'{count} clients'**
  String clientsCountLabel(int count);

  /// No description provided for @notListed.
  ///
  /// In en, this message translates to:
  /// **'Hidden from the coach list'**
  String get notListed;

  /// No description provided for @listed.
  ///
  /// In en, this message translates to:
  /// **'Shown in the coach list'**
  String get listed;

  /// No description provided for @sessionExpired.
  ///
  /// In en, this message translates to:
  /// **'Your session ended. Sign in again.'**
  String get sessionExpired;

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

  /// No description provided for @weekdaySun.
  ///
  /// In en, this message translates to:
  /// **'Sun'**
  String get weekdaySun;

  /// No description provided for @todayShort.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get todayShort;

  /// No description provided for @tomorrowShort.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get tomorrowShort;

  /// No description provided for @month1.
  ///
  /// In en, this message translates to:
  /// **'January'**
  String get month1;

  /// No description provided for @month2.
  ///
  /// In en, this message translates to:
  /// **'February'**
  String get month2;

  /// No description provided for @month3.
  ///
  /// In en, this message translates to:
  /// **'March'**
  String get month3;

  /// No description provided for @month4.
  ///
  /// In en, this message translates to:
  /// **'April'**
  String get month4;

  /// No description provided for @month5.
  ///
  /// In en, this message translates to:
  /// **'May'**
  String get month5;

  /// No description provided for @month6.
  ///
  /// In en, this message translates to:
  /// **'June'**
  String get month6;

  /// No description provided for @month7.
  ///
  /// In en, this message translates to:
  /// **'July'**
  String get month7;

  /// No description provided for @month8.
  ///
  /// In en, this message translates to:
  /// **'August'**
  String get month8;

  /// No description provided for @month9.
  ///
  /// In en, this message translates to:
  /// **'September'**
  String get month9;

  /// No description provided for @month10.
  ///
  /// In en, this message translates to:
  /// **'October'**
  String get month10;

  /// No description provided for @month11.
  ///
  /// In en, this message translates to:
  /// **'November'**
  String get month11;

  /// No description provided for @month12.
  ///
  /// In en, this message translates to:
  /// **'December'**
  String get month12;

  /// No description provided for @mealBreakfast.
  ///
  /// In en, this message translates to:
  /// **'Breakfast'**
  String get mealBreakfast;

  /// No description provided for @mealLunch.
  ///
  /// In en, this message translates to:
  /// **'Lunch'**
  String get mealLunch;

  /// No description provided for @mealDinner.
  ///
  /// In en, this message translates to:
  /// **'Dinner'**
  String get mealDinner;

  /// No description provided for @mealSnack.
  ///
  /// In en, this message translates to:
  /// **'Snack'**
  String get mealSnack;

  /// No description provided for @fullNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get fullNameLabel;

  /// No description provided for @libraryCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Programs and sessions'**
  String get libraryCardTitle;

  /// No description provided for @libraryCardBody.
  ///
  /// In en, this message translates to:
  /// **'Every program and session you wrote, in one place.'**
  String get libraryCardBody;

  /// No description provided for @demoBadgeNote.
  ///
  /// In en, this message translates to:
  /// **'DEMO · not saved'**
  String get demoBadgeNote;

  /// No description provided for @trainingWeekdays.
  ///
  /// In en, this message translates to:
  /// **'Training days: {days}'**
  String trainingWeekdays(String days);

  /// No description provided for @noTrainingDays.
  ///
  /// In en, this message translates to:
  /// **'No training days set'**
  String get noTrainingDays;

  /// No description provided for @nutritionNumbers.
  ///
  /// In en, this message translates to:
  /// **'Numbers'**
  String get nutritionNumbers;

  /// No description provided for @restSecondsShort.
  ///
  /// In en, this message translates to:
  /// **'{n}s'**
  String restSecondsShort(int n);

  /// No description provided for @macroProtein.
  ///
  /// In en, this message translates to:
  /// **'P {value}'**
  String macroProtein(String value);

  /// No description provided for @macroCarbs.
  ///
  /// In en, this message translates to:
  /// **'C {value}'**
  String macroCarbs(String value);

  /// No description provided for @macroFat.
  ///
  /// In en, this message translates to:
  /// **'F {value}'**
  String macroFat(String value);

  /// No description provided for @weeksCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No weeks} =1{1 week} other{{count} weeks}}'**
  String weeksCount(int count);

  /// No description provided for @tileClients.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No active clients} =1{Active client} other{Active clients}}'**
  String tileClients(int count);

  /// No description provided for @tileSessions.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No sessions today} =1{Session today} other{Sessions today}}'**
  String tileSessions(int count);

  /// No description provided for @tileMessages.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No new messages} =1{New message} other{New messages}}'**
  String tileMessages(int count);

  /// No description provided for @tileMeals.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No meals} =1{Meal in the library} other{Meals in the library}}'**
  String tileMeals(int count);

  /// No description provided for @countSessionsWeek.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No sessions this week} =1{1 session this week} other{{count} sessions this week}}'**
  String countSessionsWeek(int count);

  /// No description provided for @countUnread.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No new messages} =1{1 new message} other{{count} new messages}}'**
  String countUnread(int count);

  /// No description provided for @coachOnboardingOneA.
  ///
  /// In en, this message translates to:
  /// **'EVERY CLIENT'**
  String get coachOnboardingOneA;

  /// No description provided for @coachOnboardingOneB.
  ///
  /// In en, this message translates to:
  /// **'IN ONE PLACE'**
  String get coachOnboardingOneB;

  /// No description provided for @coachOnboardingOneBody.
  ///
  /// In en, this message translates to:
  /// **'Programs, sessions and answers,\nfor everyone you coach'**
  String get coachOnboardingOneBody;

  /// No description provided for @coachOnboardingTwoA.
  ///
  /// In en, this message translates to:
  /// **'BUILD THE'**
  String get coachOnboardingTwoA;

  /// No description provided for @coachOnboardingTwoB.
  ///
  /// In en, this message translates to:
  /// **'PROGRAM'**
  String get coachOnboardingTwoB;

  /// No description provided for @coachOnboardingTwoBody.
  ///
  /// In en, this message translates to:
  /// **'Sessions and meals, put together\nin a minute'**
  String get coachOnboardingTwoBody;

  /// No description provided for @coachOnboardingThreeA.
  ///
  /// In en, this message translates to:
  /// **'STAY IN'**
  String get coachOnboardingThreeA;

  /// No description provided for @coachOnboardingThreeB.
  ///
  /// In en, this message translates to:
  /// **'THE WORK'**
  String get coachOnboardingThreeB;

  /// No description provided for @coachOnboardingThreeBody.
  ///
  /// In en, this message translates to:
  /// **'Their chat, their progress,\none screen'**
  String get coachOnboardingThreeBody;

  /// No description provided for @coachOnboardingFinish.
  ///
  /// In en, this message translates to:
  /// **'GET STARTED'**
  String get coachOnboardingFinish;

  /// No description provided for @coachOnboardingNext.
  ///
  /// In en, this message translates to:
  /// **'NEXT'**
  String get coachOnboardingNext;

  /// No description provided for @coachOnboardingSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get coachOnboardingSkip;

  /// No description provided for @pendingApproval.
  ///
  /// In en, this message translates to:
  /// **'Your account is waiting for admin approval.'**
  String get pendingApproval;

  /// No description provided for @pendingApprovalBody.
  ///
  /// In en, this message translates to:
  /// **'The coach app opens once the admin approves your account. Check again after that, or sign in again later.'**
  String get pendingApprovalBody;

  /// No description provided for @applicationRejectedTitle.
  ///
  /// In en, this message translates to:
  /// **'Your coach application was not approved.'**
  String get applicationRejectedTitle;

  /// No description provided for @applicationRejectedBody.
  ///
  /// In en, this message translates to:
  /// **'Sign in with another account, or contact the admin to ask what to fix.'**
  String get applicationRejectedBody;

  /// No description provided for @checkAgain.
  ///
  /// In en, this message translates to:
  /// **'Check again'**
  String get checkAgain;

  /// No description provided for @statusDraft.
  ///
  /// In en, this message translates to:
  /// **'Not submitted yet'**
  String get statusDraft;

  /// No description provided for @statusPending.
  ///
  /// In en, this message translates to:
  /// **'Pending review'**
  String get statusPending;

  /// No description provided for @statusApproved.
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get statusApproved;

  /// No description provided for @statusRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get statusRejected;

  /// No description provided for @submittedOn.
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get submittedOn;

  /// No description provided for @exerciseNameHint.
  ///
  /// In en, this message translates to:
  /// **'Bench Press'**
  String get exerciseNameHint;

  /// No description provided for @mealNameHint.
  ///
  /// In en, this message translates to:
  /// **'Chicken and rice'**
  String get mealNameHint;

  /// No description provided for @signInMissingFields.
  ///
  /// In en, this message translates to:
  /// **'Enter your email and password.'**
  String get signInMissingFields;

  /// No description provided for @reviewNoteLabel.
  ///
  /// In en, this message translates to:
  /// **'NOTE FROM THE ADMIN'**
  String get reviewNoteLabel;

  /// No description provided for @reapplyLine.
  ///
  /// In en, this message translates to:
  /// **'If you want to try again, contact the admin.'**
  String get reapplyLine;

  /// No description provided for @alreadyHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'Already have an account?'**
  String get alreadyHaveAccount;

  /// No description provided for @becomeCoachBody.
  ///
  /// In en, this message translates to:
  /// **'Train clients on your own terms. Build the plans, set your price, and let the app handle the rest.'**
  String get becomeCoachBody;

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

  /// No description provided for @certifications.
  ///
  /// In en, this message translates to:
  /// **'Certifications'**
  String get certifications;

  /// No description provided for @change.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get change;

  /// No description provided for @chooseCountry.
  ///
  /// In en, this message translates to:
  /// **'Choose your country'**
  String get chooseCountry;

  /// No description provided for @coachBenefit1Body.
  ///
  /// In en, this message translates to:
  /// **'Design workout plans for your clients'**
  String get coachBenefit1Body;

  /// No description provided for @coachBenefit1Title.
  ///
  /// In en, this message translates to:
  /// **'Create Custom Programs'**
  String get coachBenefit1Title;

  /// No description provided for @coachBenefit2Body.
  ///
  /// In en, this message translates to:
  /// **'Track progress and performance'**
  String get coachBenefit2Body;

  /// No description provided for @coachBenefit2Title.
  ///
  /// In en, this message translates to:
  /// **'Manage Your Clients'**
  String get coachBenefit2Title;

  /// No description provided for @coachBenefit3Body.
  ///
  /// In en, this message translates to:
  /// **'Reach more people and grow your brand'**
  String get coachBenefit3Body;

  /// No description provided for @coachBenefit3Title.
  ///
  /// In en, this message translates to:
  /// **'Grow Your Community'**
  String get coachBenefit3Title;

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

  /// No description provided for @coachRegistration.
  ///
  /// In en, this message translates to:
  /// **'Coach Registration'**
  String get coachRegistration;

  /// No description provided for @confirmAction.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirmAction;

  /// No description provided for @country.
  ///
  /// In en, this message translates to:
  /// **'Country'**
  String get country;

  /// No description provided for @dateOfBirth.
  ///
  /// In en, this message translates to:
  /// **'Date of Birth'**
  String get dateOfBirth;

  /// No description provided for @documentAttached.
  ///
  /// In en, this message translates to:
  /// **'Receipt attached'**
  String get documentAttached;

  /// No description provided for @emailAddress.
  ///
  /// In en, this message translates to:
  /// **'Email Address'**
  String get emailAddress;

  /// No description provided for @fullName.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get fullName;

  /// No description provided for @goToLogin.
  ///
  /// In en, this message translates to:
  /// **'Go to Login'**
  String get goToLogin;

  /// No description provided for @login.
  ///
  /// In en, this message translates to:
  /// **'Login'**
  String get login;

  /// No description provided for @nextStep.
  ///
  /// In en, this message translates to:
  /// **'Next Step'**
  String get nextStep;

  /// No description provided for @personalInformation.
  ///
  /// In en, this message translates to:
  /// **'Personal Information'**
  String get personalInformation;

  /// No description provided for @phone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get phone;

  /// No description provided for @professionalInformation.
  ///
  /// In en, this message translates to:
  /// **'Professional Information'**
  String get professionalInformation;

  /// No description provided for @receiptReady.
  ///
  /// In en, this message translates to:
  /// **'Ready to send with your application'**
  String get receiptReady;

  /// No description provided for @registerAsCoach.
  ///
  /// In en, this message translates to:
  /// **'Register as a Coach'**
  String get registerAsCoach;

  /// No description provided for @searchCountries.
  ///
  /// In en, this message translates to:
  /// **'Search for a country'**
  String get searchCountries;

  /// No description provided for @skip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skip;

  /// No description provided for @specialities.
  ///
  /// In en, this message translates to:
  /// **'Specialities'**
  String get specialities;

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

  /// No description provided for @submitApplication.
  ///
  /// In en, this message translates to:
  /// **'Submit for review'**
  String get submitApplication;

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

  /// No description provided for @tellUsAboutYourself.
  ///
  /// In en, this message translates to:
  /// **'Tell us about yourself'**
  String get tellUsAboutYourself;

  /// No description provided for @tellUsWhatYouCoach.
  ///
  /// In en, this message translates to:
  /// **'What do you coach?'**
  String get tellUsWhatYouCoach;

  /// No description provided for @underReview.
  ///
  /// In en, this message translates to:
  /// **'Your application is under review. You will get in once the admin approves it.'**
  String get underReview;

  /// No description provided for @uploadDocument.
  ///
  /// In en, this message translates to:
  /// **'Upload the receipt photo'**
  String get uploadDocument;

  /// No description provided for @uploadingDocument.
  ///
  /// In en, this message translates to:
  /// **'Uploading...'**
  String get uploadingDocument;

  /// No description provided for @verificationBody.
  ///
  /// In en, this message translates to:
  /// **'Upload a picture of the transfer receipt for your subscription. The admin reviews it before your account is approved.'**
  String get verificationBody;

  /// No description provided for @verificationTitle.
  ///
  /// In en, this message translates to:
  /// **'Payment receipt'**
  String get verificationTitle;

  /// No description provided for @yearsExperience.
  ///
  /// In en, this message translates to:
  /// **'Years of experience'**
  String get yearsExperience;

  /// No description provided for @createCoachAccount.
  ///
  /// In en, this message translates to:
  /// **'Create your coach account'**
  String get createCoachAccount;

  /// No description provided for @createCoachAccountBody.
  ///
  /// In en, this message translates to:
  /// **'You will use this to sign in once the admin approves you.'**
  String get createCoachAccountBody;

  /// No description provided for @confirmEmailThenSignIn.
  ///
  /// In en, this message translates to:
  /// **'Confirm your email, then sign in.'**
  String get confirmEmailThenSignIn;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @continueLabel.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueLabel;

  /// No description provided for @specialityStrength.
  ///
  /// In en, this message translates to:
  /// **'Strength'**
  String get specialityStrength;

  /// No description provided for @specialityFatLoss.
  ///
  /// In en, this message translates to:
  /// **'Fat loss'**
  String get specialityFatLoss;

  /// No description provided for @specialityMobility.
  ///
  /// In en, this message translates to:
  /// **'Mobility'**
  String get specialityMobility;

  /// No description provided for @specialityHiit.
  ///
  /// In en, this message translates to:
  /// **'HIIT'**
  String get specialityHiit;

  /// No description provided for @specialityBodybuilding.
  ///
  /// In en, this message translates to:
  /// **'Bodybuilding'**
  String get specialityBodybuilding;

  /// No description provided for @specialityPowerlifting.
  ///
  /// In en, this message translates to:
  /// **'Powerlifting'**
  String get specialityPowerlifting;

  /// No description provided for @specialityHomeTraining.
  ///
  /// In en, this message translates to:
  /// **'Home training'**
  String get specialityHomeTraining;

  /// No description provided for @specialityPostpartum.
  ///
  /// In en, this message translates to:
  /// **'Postpartum'**
  String get specialityPostpartum;

  /// No description provided for @countryEgypt.
  ///
  /// In en, this message translates to:
  /// **'Egypt'**
  String get countryEgypt;

  /// No description provided for @countrySaudiArabia.
  ///
  /// In en, this message translates to:
  /// **'Saudi Arabia'**
  String get countrySaudiArabia;

  /// No description provided for @countryUnitedArabEmirates.
  ///
  /// In en, this message translates to:
  /// **'United Arab Emirates'**
  String get countryUnitedArabEmirates;

  /// No description provided for @countryKuwait.
  ///
  /// In en, this message translates to:
  /// **'Kuwait'**
  String get countryKuwait;

  /// No description provided for @countryQatar.
  ///
  /// In en, this message translates to:
  /// **'Qatar'**
  String get countryQatar;

  /// No description provided for @countryJordan.
  ///
  /// In en, this message translates to:
  /// **'Jordan'**
  String get countryJordan;

  /// No description provided for @countryBahrain.
  ///
  /// In en, this message translates to:
  /// **'Bahrain'**
  String get countryBahrain;

  /// No description provided for @countryOman.
  ///
  /// In en, this message translates to:
  /// **'Oman'**
  String get countryOman;

  /// No description provided for @countryMorocco.
  ///
  /// In en, this message translates to:
  /// **'Morocco'**
  String get countryMorocco;

  /// No description provided for @countryTunisia.
  ///
  /// In en, this message translates to:
  /// **'Tunisia'**
  String get countryTunisia;

  /// No description provided for @countryAlgeria.
  ///
  /// In en, this message translates to:
  /// **'Algeria'**
  String get countryAlgeria;

  /// No description provided for @countryOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get countryOther;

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
  /// **'Enter the email on your coach account and we will send a six-digit code.'**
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

  /// No description provided for @resetCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Six-digit code'**
  String get resetCodeLabel;

  /// No description provided for @newPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get newPasswordLabel;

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

  /// No description provided for @resetCodeRejected.
  ///
  /// In en, this message translates to:
  /// **'That code is wrong or has expired.'**
  String get resetCodeRejected;

  /// No description provided for @resetEmailFailed.
  ///
  /// In en, this message translates to:
  /// **'We could not send the code. Try again.'**
  String get resetEmailFailed;

  /// No description provided for @resetPasswordTooShort.
  ///
  /// In en, this message translates to:
  /// **'The password needs at least 6 characters.'**
  String get resetPasswordTooShort;

  /// No description provided for @resetEnterEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get resetEnterEmail;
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
