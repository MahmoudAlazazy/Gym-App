import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import '../../../features/auth/presentation/auth_controller.dart';
import '../../../features/auth/presentation/registration_controller.dart';
import '../../../features/auth/presentation/screens/auth_screen.dart';
import '../../../features/auth/presentation/screens/register_screen.dart';
import '../../../features/auth/presentation/screens/sign_in_screen.dart';
import '../../../features/auth/presentation/screens/verify_email_screen.dart';
import '../../../features/auth/presentation/signup_reason.dart';
import '../../../features/chat/presentation/chat_controller.dart';
import '../../../features/chat/presentation/screens/chat_screen.dart';
import '../../../features/coaches/domain/entities/coach.dart';
import '../../../features/coaches/presentation/coaches_controller.dart';
import '../../../features/coaches/presentation/screens/coach_profile_screen.dart';
import '../../../features/coaches/presentation/screens/coaches_screen.dart';
import '../../../features/form_check/presentation/form_check_send_controller.dart';
import '../../../features/form_check/presentation/screens/form_check_screen.dart';
import '../../../features/home/presentation/home_controller.dart';
import '../../../features/home/presentation/screens/home_screen.dart';
import '../../../features/meals/domain/entities/meal_entry.dart';
import '../../../features/meals/presentation/screens/meal_check_in_screen.dart';
import '../../../features/memberships/domain/entities/membership_plan.dart';
import '../../../features/memberships/presentation/memberships_controller.dart';
import '../../../features/memberships/presentation/screens/membership_confirmation_screen.dart';
import '../../../features/memberships/presentation/screens/memberships_screen.dart';
import '../../../features/workouts/presentation/screens/workout_detail_screen.dart';
import '../../../features/workouts/presentation/screens/active_session_screen.dart';
import '../../../features/notifications/presentation/notifications_controller.dart';
import '../../../features/notifications/presentation/screens/notifications_screen.dart';
import '../../../features/notifications/presentation/widgets/notification_announcer.dart';
import '../../../features/onboarding/domain/entities/goal_profile.dart';
import '../../../features/onboarding/presentation/goal_profile_controller.dart';
import '../../../features/onboarding/presentation/questionnaire_flow.dart';
import '../../../features/onboarding/presentation/screens/onboarding_screen.dart';
import '../../../features/onboarding/presentation/screens/splash_screen.dart';
import '../../../features/plan/presentation/screens/programme_screen.dart';
import '../../../features/plan/presentation/screens/your_plan_screen.dart';
import '../../../features/plan/presentation/week_plan_controller.dart';
import '../../../features/profile/presentation/profile_controller.dart';
import '../../../features/profile/presentation/screens/profile_screen.dart';
import '../../../features/progress/presentation/progress_controller.dart';
import '../../../features/progress/presentation/screens/progress_screen.dart';
import '../../../features/targets/domain/target_calculator.dart';
import '../../../features/targets/presentation/screens/targets_screen.dart';
import '../../../features/workouts/presentation/screens/program_week_screen.dart';
import '../../../features/workouts/presentation/screens/session_log_screen.dart';
import '../../../features/workouts/presentation/screens/workout_builder_screen.dart';
import '../../di/service_locator.dart';
import '../../session/session_gate.dart';
import '../navigation/session_screens.dart';
import 'root_shell.dart';
import '../../../features/auth/presentation/screens/reset_password_screen.dart';
import '../../../features/catalogue/presentation/screens/exercise_browse_screen.dart';
import '../../../features/checkout/presentation/screens/checkout_screen.dart';
import '../../../features/credits/presentation/screens/credits_screen.dart';
import '../../../features/home/presentation/screens/workout_home_screen.dart';
import '../../../features/onboarding/presentation/screens/journey_screens.dart';
import '../../../features/plan/presentation/screens/client_plan_screen.dart';
import '../../../features/workouts/presentation/screens/exercise_detail_screen.dart';
import '../../../features/workouts/presentation/screens/muscle_map_screen.dart';
import '../../../features/workouts/presentation/screens/push_day_screen.dart';
import '../../../features/workouts/presentation/screens/workout_plan_screen.dart';
import 'args.dart';
import 'hosts/catalogue_picker_host.dart';
import 'hosts/entry_bar_host.dart';
import 'hosts/meal_log_host.dart';
import 'route_error_screen.dart';
import 'screen_index_screen.dart';

/// Route table. START_SCREEN lets a build open straight on one screen,
/// which is how each screen is screenshotted for design review.
abstract final class AppRoutes {
  static const String splash = '/';
  static const String onboarding = '/onboarding';
  static const String formCheck = '/form-check';
  static const String notifications = '/notifications';
  static const String coaches = '/coaches';
  static const String coachProfile = '/coach-profile';
  static const String register = '/register';
  static const String signIn = '/sign-in';
  static const String auth = '/auth';
  static const String questionnaire = '/questionnaire';
  static const String home = '/home';
  static const String memberships = '/memberships';
  static const String membershipCheckout = '/memberships/checkout';
  static const String profile = '/profile';
  static const String yourPlan = '/plan';
  static const String progress = '/progress';
  static const String chat = '/chat';
  static const String workoutDetail = '/workout-detail';
  static const String programme = '/programme';
  static const String session = '/session';
  static const String targets = '/coach/client/targets';
  static const String programWeek = '/coach/program';
  static const String workoutBuilder = '/coach/workout';
  static const String sessionLog = '/session-log';
  static const String mealLog = '/meals';
  static const String mealCheckIn = '/meals/check-in';
  static const String missingSchema = '/setup';
  static const String journeyIntro = '/journey-intro';
  static const String registrationSuccess = '/registration-success';
  static const String verifyEmail = '/verify-email';
  static const String resetPassword = '/reset-password';
  static const String checkout = '/checkout';
  static const String credits = '/credits';
  static const String clientPlan = '/plan/client';
  static const String workoutHome = '/workout-home';
  static const String exerciseBrowse = '/exercises';
  static const String exerciseDetail = '/exercises/detail';
  static const String exercisePicker = '/exercises/picker';
  static const String muscleMap = '/exercises/muscle-map';
  static const String pushDay = '/workouts/push-day';
  static const String workoutPlan = '/workouts/plan';
  static const String screenIndex = '/screens';

  /// The route each session decision opens on. One place, so the gate and the
  /// table cannot drift apart.
  static String routeFor(SessionDecision decision) => switch (decision.destination) {
        SessionDestination.onboarding => onboarding,
        SessionDestination.clientQuestionnaire => questionnaire,
        SessionDestination.clientStart => coaches,
        SessionDestination.missingSchema => missingSchema,
      };

  static const String _start = String.fromEnvironment('START_SCREEN');

  /// On web a screen can also be opened by URL, which is how the design
  /// review screenshots are taken:  .../?screen=coaches
  static String? get _fromUrl {
    if (!kIsWeb) return null;
    final value = Uri.base.queryParameters['screen'];
    return (value == null || value.isEmpty) ? null : value;
  }

  static String get startRoute {
    final requested = _fromUrl ?? (_start.isEmpty ? null : _start);
    if (requested == null) return splash;
    // Any registered route can be opened by name or by path, so the design and
    // capture tooling reaches every screen and not a chosen few. An unknown
    // name falls back to the splash rather than to a blank route.
    final key = requested.startsWith('/') ? requested : '/$requested';
    return map.containsKey(key) ? key : splash;
  }

  /// The one route factory. A name that is not in the table lands on the route
  /// error screen, and each builder validates its own typed argument, so a bad
  /// deep link says what happened instead of throwing in a widget's build.
  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    final builder = map[settings.name];
    if (builder == null) {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => RouteErrorScreen(route: settings.name ?? '(no route name)'),
      );
    }
    return MaterialPageRoute<void>(settings: settings, builder: builder);
  }

  /// After a sign-in the session decides where the app opens, not the pill he
  /// tapped before signing in: the database role and any coach application are
  /// the truth, and the gate already knows how to read them.
  static Future<void> _afterSignIn(BuildContext context) async {
    final decision = await ServiceLocator.sessionGate.decide();
    if (!context.mounted) return;
    // Nothing signed-out stays in the stack: back from the coach list closes the
    // app, it does not return to the sign-in form.
    await Navigator.of(context)
        .pushNamedAndRemoveUntil(routeFor(decision), (_) => false, arguments: decision);
  }

  /// The bell and the list share one controller per screen, built from the
  /// locator, so the badge and the rows cannot disagree.
  static Widget _profileScreen(BuildContext context) => ProfileScreen(
        controller: ProfileController(
          loadCurrentUser: ServiceLocator.loadCurrentUser,
          loadOffers: ServiceLocator.loadMembershipOffers,
          avatarRepository: ServiceLocator.avatarRepository,
        ),
        onOpenMemberships: () => Navigator.of(context).pushNamed(memberships),
        onOpenFormCheck: () => Navigator.of(context).pushNamed(formCheck),
        onSignOut: () async {
          await AuthController(signOut: ServiceLocator.signOut).signOut();
          if (context.mounted) {
            unawaited(Navigator.of(context)
                .pushNamedAndRemoveUntil(onboarding, (_) => false));
          }
        },
      );

  /// The client's five-tab shell. The first tab is passed in because it is the
  /// coaches list before he has a coach and Home after, and both of them are a
  /// tab inside the bar, never a page on top of it.
  static Widget _clientShell(
    BuildContext context, {
    required Widget first,
    required String firstLabel,
    required IconData firstIcon,
    required NotificationsController bell,
    VoidCallback? firstOnTap,
  }) {
    final l = AppLocalizations.of(context);
    return RootShell(
      tabs: clientTabs(
        l: l,
        firstTabLabel: firstLabel,
        firstTabIcon: firstIcon,
        firstTabOnTap: firstOnTap,
        home: NotificationAnnouncer(
          controller: bell,
          presenter: ServiceLocator.notificationPresenter,
          child: first,
        ),
        plan: EntryBarHost(
          entries: [
            NavEntry(
                AppLocalizations.of(context).navClientPlan,
                () => Navigator.of(context).pushNamed(clientPlan,
                    arguments: const ClientPlanArgs(sessions: []))),
          ],
          child: YourPlanScreen(controller: WeekPlanController(ServiceLocator.loadWeekPlan)),
        ),
        progress: ProgressScreen(controller: ProgressController(ServiceLocator.loadProgress)),
        chat: ChatScreen(
          controller: ChatController(
            load: ServiceLocator.loadConversation,
            send: ServiceLocator.sendChatMessage,
            watch: ServiceLocator.watchConversation,
            sendAttachment: ServiceLocator.sendChatAttachment,
            watchTyping: ServiceLocator.watchPeerTyping,
            setTyping: ServiceLocator.setChatTyping,
          ),
          onCheckInMeal: () => Navigator.of(context).pushNamed(mealCheckIn),
        ),
        profile: EntryBarHost(
          entries: [
            NavEntry(AppLocalizations.of(context).navCredits, () => Navigator.of(context).pushNamed(credits)),
            NavEntry(AppLocalizations.of(context).navAllScreens, () => Navigator.of(context).pushNamed(screenIndex)),
          ],
          child: _profileScreen(context),
        ),
      ),
    );
  }

  static NotificationsController _notificationsController() =>
      NotificationsController(repository: ServiceLocator.notificationsRepository);

  /// One controller for the auth routes, built from the locator.
  static AuthController _authController() => AuthController(
        loadCurrentUser: ServiceLocator.loadCurrentUser,
        signIn: ServiceLocator.signIn,
        signUp: ServiceLocator.signUp,
        signOut: ServiceLocator.signOut,
        verifyEmail: ServiceLocator.verifyEmail,
        resendVerification: ServiceLocator.resendVerification,
        forgotPassword: ServiceLocator.forgotPassword,
        resetPassword: ServiceLocator.resetPassword,
      );

  static Map<String, WidgetBuilder> get map => {
        splash: (_) => SplashScreen(gate: ServiceLocator.sessionGate),
        onboarding: (_) => const OnboardingScreen(),
        formCheck: (_) => FormCheckScreen(
              controller: FormCheckSendController(
                upload: ServiceLocator.uploadFormCheckClip,
                save: ServiceLocator.saveFormCheckClip,
              ),
            ),
        // The coaches list is the first screen after signing in, so it lives in
        // the shell with the bar under it like any other first tab.
        coaches: (context) => _clientShell(
              context,
              bell: _notificationsController()..load(),
              firstLabel: AppLocalizations.of(context).allCoaches,
              firstIcon: Icons.people_outline_rounded,
              first: CoachesScreen(
                controller: CoachesController(ServiceLocator.loadCoaches),
              ),
            ),
        // The card passes the coach it was built from, so his page shows him
        // and not the reference coach.
        coachProfile: (context) {
          final args = ModalRoute.of(context)?.settings.arguments;
          // The profile prices this coach, and the plan he picks is what the
          // checkout subscribes him to.
          void subscribe(MembershipPlan plan) => Navigator.of(context)
              .pushNamed(membershipCheckout, arguments: plan);
          if (args is CoachProfileArgs) {
            return CoachProfileScreen(
              coach: args.coach,
              name: args.name,
              photoAsset: args.photoAsset,
              loadPlans: ServiceLocator.loadCoachPlans,
              onSubscribe: subscribe,
            );
          }
          return CoachProfileScreen(
            coach: args is Coach ? args : null,
            loadPlans: ServiceLocator.loadCoachPlans,
            onSubscribe: subscribe,
          );
        },
        membershipCheckout: (context) {
          final plan = ModalRoute.of(context)?.settings.arguments as MembershipPlan?;
          final controller = MembershipsController(
            ServiceLocator.loadMembershipOffers,
            upload: ServiceLocator.uploadMembershipReceipt,
            submit: ServiceLocator.submitMembershipRequest,
          );
          return MembershipConfirmationScreen(
            plan: plan!,
            coachName: null,
            demo: controller.isDemo,
            onUploadReceipt: controller.isDemo ? null : controller.uploadReceipt,
            onSubmit: controller.isDemo ? null : (path) => controller.submitReceipt(plan, path),
            onSaved: controller.isDemo ? null : ServiceLocator.notificationPresenter.ensurePermission,
          );
        },
        // This app makes clients: a coach registers in the coach app, so there
        // is no fork to ask about and no coach destination to send him to.
        auth: (context) {
          final draft = ServiceLocator.registrationDraft..restore();
          return AuthScreen(
            controller: _authController(),
            onSignedUp: (fullName, email, password) {
              draft.keep(fullName: fullName, email: email, password: password);
              unawaited(Navigator.of(context).pushReplacementNamed(questionnaire));
            },
            onSignedIn: () => unawaited(_afterSignIn(context)),
          );
        },
        signIn: (context) => SignInScreen(
              controller: _authController(),
              // The gate decides, so signing in here lands where a reopened app
              // would: the coach list for a client with answers on file.
              onSignedIn: () => unawaited(_afterSignIn(context)),
              // A new person picks client or coach first, then lands on the
              // register form with that choice; the fork is not lost.
              onRegister: () => unawaited(
                  Navigator.of(context).pushReplacementNamed(register)),
            ),
        // The form creates nothing. What he typed waits in the draft while the
        // questionnaire runs, and the account is made on the last step.
        register: (context) {
          final draft = ServiceLocator.registrationDraft..restore();
          return RegisterScreen(
            controller: _authController(),
            initialName: draft.fullName.isEmpty ? null : draft.fullName,
            initialEmail: draft.email.isEmpty ? null : draft.email,
            onContinue: (fullName, email, password) {
              draft.keep(fullName: fullName, email: email, password: password);
              unawaited(Navigator.of(context).pushReplacementNamed(questionnaire));
            },
            onGoToSignIn: () => unawaited(
                Navigator.of(context).pushReplacementNamed(signIn)),
          );
        },
        questionnaire: (context) {
          final t = AppLocalizations.of(context);
          final navigator = Navigator.of(context);
          final draft = ServiceLocator.registrationDraft..restore();
          final goals = GoalProfileController(initial: draft.answers);
          final auth = _authController();
          final registration = RegistrationController(
            auth: auth,
            draft: draft,
            saveAnswers: ServiceLocator.saveGoalAnswers,
          );
          return QuestionnaireFlow(
            controller: goals,
            onFinish: () async {
              final result = await registration.submit(goals.answers);
              switch (result) {
                case RegistrationResult.created:
                  return null;
                case RegistrationResult.needsConfirmation:
                  // The server wants the address confirmed: the account is not
                  // usable until the code is in, so the answers wait in the
                  // draft and go up right after verification.
                  await navigator.push(
                    MaterialPageRoute<void>(
                      builder: (_) => VerifyEmailScreen(
                        controller: auth,
                        onVerified: () => unawaited(() async {
                          await registration.submit(goals.answers);
                          unawaited(navigator.pushNamedAndRemoveUntil(coaches, (_) => false));
                        }()),
                      ),
                    ),
                  );
                  return t.confirmYourEmail;
                case RegistrationResult.failed:
                  // Once the account exists the only thing left is the answer
                  // save, and pressing again retries just that.
                  if (auth.user != null) return t.accountCreatedAnswersPending;
                  return signUpReason(registration.failureReason, t);
              }
            },
            onEditCredentials: () => unawaited(navigator.pushReplacementNamed(register)),
            onDone: () => unawaited(navigator.pushNamedAndRemoveUntil(coaches, (_) => false)),
          );
        },
        profile: _profileScreen,
        // The announcer wraps home so the live feed runs while he is anywhere
        // on the main screen: the badge moves and the phone gets a line, not
        // just the badge.
        // One shell, one bar, five siblings: the client's root tabs swap in
        // place and each keeps its own state.
        home: (context) {
          final l = AppLocalizations.of(context);
          final bell = _notificationsController()..load();
          final homeController = HomeController(ServiceLocator.loadHomeOverview);
          // Until he has a coach the first tab is the coaches list itself, and
          // it says so; once he subscribes the same tab is Home again.
          return AnimatedBuilder(
            animation: homeController,
            builder: (context, _) {
              final noCoach = homeController.overview?.coach == null;
              return _clientShell(
                context,
                bell: bell,
                firstLabel: noCoach ? l.allCoaches : l.navHome,
                firstIcon: noCoach ? Icons.people_outline_rounded : Icons.home_rounded,
                first: noCoach
                    ? CoachesScreen(controller: CoachesController(ServiceLocator.loadCoaches))
                    : EntryBarHost(
                        entries: [
                          NavEntry(AppLocalizations.of(context).navWorkoutHome,
                              () => Navigator.of(context).pushNamed(workoutHome)),
                        ],
                        child: HomeScreen(
                        controller: homeController,
                        notifications: bell,
                        showTabBar: false,
                        onNotifications: () => Navigator.of(context).pushNamed(notifications),
                        onMessageCoach: () => Navigator.of(context).pushNamed(chat),
                        onOpenToday: (assignmentId) async {
                          await Navigator.of(context)
                              .pushNamed(workoutDetail, arguments: assignmentId);
                          // A finished session changes the ring and the streak.
                          await homeController.load();
                        },
                        onOpenCoaches: () async {
                          await Navigator.of(context).pushNamed(coaches);
                          await homeController.load();
                        },
                      ),
                      ),
              );
            },
          );
        },
        notifications: (_) => NotificationsScreen(controller: _notificationsController()..load()),
        progress: (_) => ProgressScreen(controller: ProgressController(ServiceLocator.loadProgress)),
        chat: (context) => ChatScreen(
              onCheckInMeal: () =>
                  Navigator.of(context).pushNamed(mealCheckIn),
              controller: ChatController(
                load: ServiceLocator.loadConversation,
                send: ServiceLocator.sendChatMessage,
                watch: ServiceLocator.watchConversation,
                sendAttachment: ServiceLocator.sendChatAttachment,
                watchTyping: ServiceLocator.watchPeerTyping,
                setTyping: ServiceLocator.setChatTyping,
              ),
            ),
        programme: (context) => ProgrammeScreen(
              controller: ProgrammeController(ServiceLocator.programmeSource),
            ),
        yourPlan: (_) => YourPlanScreen(
              controller: WeekPlanController(ServiceLocator.loadWeekPlan),
            ),
        session: (context) {
          final assignmentId = ModalRoute.of(context)?.settings.arguments as String?;
          return ActiveSessionScreen(
            assignmentId: assignmentId ?? '',
            detailSource: ServiceLocator.workoutDetailSource,
            sessionSource: ServiceLocator.sessionSource,
          );
        },
        workoutDetail: (context) {
          // The argument is the assignment the client tapped, so the page shows
          // that session's exercises rather than whichever one is newest.
          final assignmentId = ModalRoute.of(context)?.settings.arguments as String?;
          final source = ServiceLocator.workoutDetailSource;
          return WorkoutDetailScreen(
            assignmentId: assignmentId ?? '',
            controller: assignmentId == null || source == null
                ? null
                : WorkoutDetailController(source, assignmentId),
            onViewPlan: () => Navigator.of(context).pushNamed(programme),
            onStart: () async {
              final finished = await Navigator.of(context)
                  .pushNamed(session, arguments: assignmentId);
              // A finished session has nothing left to look at on the plan, so
              // the client lands back on home with his progress refreshed.
              if (finished == true && context.mounted) Navigator.of(context).pop(true);
            },
          );
        },
        memberships: (context) => MembershipsScreen(
              controller: MembershipsController(
                ServiceLocator.loadMembershipOffers,
                upload: ServiceLocator.uploadMembershipReceipt,
                submit: ServiceLocator.submitMembershipRequest,
              ),
              // The only real path to a plan change today: the conversation with
              // the coach who owns it. The API refuses a second open
              // subscription, so the button never pretends to switch tiers.
              onMessageCoach: () => Navigator.of(context).pushNamed(chat),
            ),
        targets: (context) {
          final name = ModalRoute.of(context)?.settings.arguments as String?;
          return TargetsScreen(
            clientName: name ?? 'Omar Hassan',
            suggestion: TargetCalculator.suggest(
              weightKg: 78.5,
              goal: FitnessGoal.buildMuscle,
              daysPerWeek: 4,
            ),
          );
        },
        programWeek: (context) => EntryBarHost(
              entries: [
                NavEntry(AppLocalizations.of(context).navWorkoutDetail,
                    () => Navigator.of(context).pushNamed(workoutDetail)),
              ],
              child: const ProgramWeekScreen(),
            ),
        workoutBuilder: (_) => const WorkoutBuilderScreen(),
        sessionLog: (_) => const SessionLogScreen(),
        // With onAddEntry the log is live: the add button opens the check-in
        // for the slot it was tapped on.
        mealLog: (context) => MealLogHost(
              load: ServiceLocator.loadMealDay,
              onAddEntry: (slot) => Navigator.of(context).pushNamed(
                mealCheckIn,
                arguments: slot,
              ),
              onAddPhoto: (slot) => Navigator.of(context).pushNamed(
                mealCheckIn,
                arguments: slot,
              ),
            ),
        // The send writes through the same use case the rest of the app uses.
        // With no backend there is no use case, so onSend stays null and the
        // screen shows its demo badge instead of a button that pretends.
        mealCheckIn: (context) {
          final slot = ModalRoute.of(context)?.settings.arguments;
          final save = ServiceLocator.saveMealCheckIn;
          return MealCheckInScreen(
            initialSlot: slot is MealSlot ? slot : MealSlot.lunch,
            // The draft carries the photo and the calories with the slot and
            // the note, so nothing the screen collected is dropped on the way
            // to the row.
            onSend: save == null
                ? null
                : (draft) {
                    unawaited(save(
                      slot: draft.slot,
                      calories: draft.calories ?? 0,
                      note: draft.note.trim().isEmpty ? null : draft.note.trim(),
                      photoBytes: draft.photoBytes,
                      libraryMealId: draft.libraryMealId,
                    ).then((_) {
                      if (context.mounted) Navigator.of(context).maybePop();
                    }));
                  },
          );
        },
        journeyIntro: (context) => EntryBarHost(
              entries: [
                NavEntry(AppLocalizations.of(context).navContinueToQuestionnaire,
                    () => Navigator.of(context).pushReplacementNamed(questionnaire)),
              ],
              child: const JourneyIntroScreen(),
            ),
        registrationSuccess: (context) => EntryBarHost(
              entries: [
                NavEntry(AppLocalizations.of(context).navFindACoach,
                    () => Navigator.of(context).pushNamedAndRemoveUntil(coaches, (_) => false)),
              ],
              child: const RegistrationSuccessScreen(),
            ),
        verifyEmail: (context) => VerifyEmailScreen(
              controller: _authController(),
              onVerified: () =>
                  Navigator.of(context).pushNamedAndRemoveUntil(coaches, (_) => false),
            ),
        resetPassword: (context) => ResetPasswordScreen(
              controller: _authController(),
              onSignedIn: () => unawaited(_afterSignIn(context)),
            ),
        checkout: (context) {
          final args =
              RouteArgs.require<CheckoutArgs>(ModalRoute.of(context)?.settings.arguments);
          if (args == null) return const RouteErrorScreen(route: checkout);
          return CheckoutScreen(plan: args.plan, coachName: args.coachName);
        },
        credits: (_) => const CreditsScreen(),
        clientPlan: (context) {
          final args =
              RouteArgs.require<ClientPlanArgs>(ModalRoute.of(context)?.settings.arguments);
          return EntryBarHost(
            entries: [
              NavEntry(AppLocalizations.of(context).navProgramWeek, () => Navigator.of(context).pushNamed(programWeek)),
            ],
            child: ClientPlanScreen(
              sessions: args?.sessions ?? const [],
              coachName: args?.coachName ?? 'Ahmed Khaled',
              onOpenSession: (session) => Navigator.of(context)
                  .pushNamed(workoutDetail, arguments: WorkoutArgs(session.assignmentId)),
            ),
          );
        },
        workoutHome: (context) => EntryBarHost(
              entries: [
                NavEntry(AppLocalizations.of(context).navWorkoutBrowse,
                    () => Navigator.of(context).pushNamed(exerciseBrowse)),
              ],
              child: WorkoutHomeScreen(
                controller: HomeController(ServiceLocator.loadHomeOverview),
                onViewPlan: () => Navigator.of(context).pushNamed(programme),
              ),
            ),
        exerciseBrowse: (context) => ExerciseBrowseScreen(
              browse: ServiceLocator.browseCatalogue,
              onOpen: (exercise) => Navigator.of(context).pushNamed(
                exerciseDetail,
                arguments: ExerciseArgs(
                  name: exercise.name,
                  targetMuscle: exercise.targetMuscle,
                  secondaryMuscles: exercise.secondaryMuscles,
                  bodyPart: exercise.bodyPart,
                  equipment: exercise.equipment,
                  instructions: exercise.instructions,
                  mediaUrl: exercise.mediaUrl,
                ),
              ),
            ),
        exerciseDetail: (context) {
          final args =
              RouteArgs.require<ExerciseArgs>(ModalRoute.of(context)?.settings.arguments);
          if (args == null) return const RouteErrorScreen(route: exerciseDetail);
          return EntryBarHost(
            entries: [
              NavEntry(AppLocalizations.of(context).navMuscleMap,
                  () => Navigator.of(context).pushNamed(muscleMap, arguments: args)),
            ],
            child: ExerciseDetailScreen(
              name: args.name,
              mediaUrl: args.mediaUrl,
              bodyPart: args.bodyPart,
              equipment: args.equipment,
              instructions: args.instructions,
              setsReps: args.setsReps,
              targetMuscle: args.targetMuscle,
              secondaryMuscles: args.secondaryMuscles,
            ),
          );
        },
        muscleMap: (context) {
          final args =
              RouteArgs.require<ExerciseArgs>(ModalRoute.of(context)?.settings.arguments);
          if (args == null) return const RouteErrorScreen(route: muscleMap);
          return MuscleMapScreen(
            exerciseName: args.name,
            targetMuscle: args.targetMuscle ?? 'Chest',
            secondaryMuscles: args.secondaryMuscles,
          );
        },
        exercisePicker: (_) => CataloguePickerHost(
              browse: ServiceLocator.browseCatalogue,
            ),
        pushDay: (context) => EntryBarHost(
              entries: [
                NavEntry(AppLocalizations.of(context).navWorkoutPlan, () => Navigator.of(context).pushNamed(workoutPlan)),
              ],
              child: const PushDayScreen(),
            ),
        workoutPlan: (_) => const WorkoutPlanScreen(),
        screenIndex: (_) => const ScreenIndexScreen(),
        missingSchema: (context) {
          final decision =
              ModalRoute.of(context)?.settings.arguments as SessionDecision?;
          return MissingSchemaScreen(
            file: decision?.missingFile ?? 'supabase/schema.sql',
            detail: decision?.detail,
          );
        },
      };
}
