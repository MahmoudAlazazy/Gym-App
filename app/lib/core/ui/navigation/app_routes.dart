import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import '../../../features/auth/domain/entities/account_type.dart';
import '../../../features/auth/presentation/auth_controller.dart';
import '../../../features/auth/presentation/screens/auth_screen.dart';
import '../../../features/auth/presentation/screens/choose_account_type_screen.dart';
import '../../../features/auth/presentation/screens/register_screen.dart';
import '../../../features/auth/presentation/screens/sign_in_screen.dart';
import '../../../features/chat/presentation/chat_controller.dart';
import '../../../features/chat/presentation/screens/chat_screen.dart';
import '../../../features/coach_clients/domain/entities/coach_client.dart';
import '../../../features/coach_clients/presentation/coach_clients_controller.dart';
import '../../../features/coach_clients/presentation/screens/client_detail_screen.dart';
import '../../../features/coach_clients/presentation/screens/coach_clients_screen.dart';
import '../../../features/coach_onboarding/presentation/coach_application_flow.dart';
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
import '../../../features/meals/presentation/screens/meal_log_screen.dart';
import '../../../features/memberships/presentation/memberships_controller.dart';
import '../../../features/memberships/presentation/screens/memberships_screen.dart';
import '../../../features/notifications/presentation/notifications_controller.dart';
import '../../../features/notifications/presentation/screens/notifications_screen.dart';
import '../../../features/notifications/presentation/widgets/notification_announcer.dart';
import '../../../features/onboarding/domain/entities/goal_profile.dart';
import '../../../features/onboarding/presentation/goal_profile_controller.dart';
import '../../../features/onboarding/presentation/questionnaire_flow.dart';
import '../../../features/onboarding/presentation/screens/onboarding_screen.dart';
import '../../../features/onboarding/presentation/screens/splash_screen.dart';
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

/// Route table. START_SCREEN lets a build open straight on one screen,
/// which is how each screen is screenshotted for design review.
abstract final class AppRoutes {
  static const String splash = '/';
  static const String onboarding = '/onboarding';
  static const String chooseAccountType = '/account-type';
  static const String formCheck = '/form-check';
  static const String notifications = '/notifications';
  static const String coaches = '/coaches';
  static const String coachProfile = '/coach-profile';
  static const String becomeCoach = '/become-a-coach';
  static const String register = '/register';
  static const String signIn = '/sign-in';
  static const String auth = '/auth';
  static const String questionnaire = '/questionnaire';
  static const String home = '/home';
  static const String memberships = '/memberships';
  static const String coachClients = '/coach/clients';
  static const String profile = '/profile';
  static const String yourPlan = '/plan';
  static const String progress = '/progress';
  static const String chat = '/chat';
  static const String coachPending = '/coach/pending';
  static const String clientDetail = '/coach/client';
  static const String targets = '/coach/client/targets';
  static const String programWeek = '/coach/program';
  static const String workoutBuilder = '/coach/workout';
  static const String sessionLog = '/session-log';
  static const String mealLog = '/meals';
  static const String mealCheckIn = '/meals/check-in';
  static const String missingSchema = '/setup';

  /// The route each session decision opens on. One place, so the gate and the
  /// table cannot drift apart.
  static String routeFor(SessionDecision decision) => switch (decision.destination) {
        SessionDestination.onboarding => onboarding,
        SessionDestination.clientQuestionnaire => questionnaire,
        SessionDestination.clientHome => home,
        SessionDestination.coachPending => coachPending,
        SessionDestination.coachClients => coachClients,
        SessionDestination.coachApplicationForm => becomeCoach,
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
    return switch (requested) {
      'onboarding' => onboarding,
      'account-type' => chooseAccountType,
      'coaches' => coaches,
      'coach-profile' => coachProfile,
      'become-a-coach' => becomeCoach,
      _ => splash,
    };
  }

  /// After a sign-in the session decides where the app opens, not the pill he
  /// tapped before signing in: the database role and any coach application are
  /// the truth, and the gate already knows how to read them.
  static Future<void> _afterSignIn(BuildContext context) async {
    final decision = await ServiceLocator.sessionGate.decide();
    if (!context.mounted) return;
    await Navigator.of(context)
        .pushReplacementNamed(routeFor(decision), arguments: decision);
  }

  /// The bell and the list share one controller per screen, built from the
  /// locator, so the badge and the rows cannot disagree.
  static Widget _profileScreen(BuildContext context) => ProfileScreen(
        controller: ProfileController(
          loadCurrentUser: ServiceLocator.loadCurrentUser,
          loadMyApplication: ServiceLocator.loadMyCoachApplication,
          loadCoach: ServiceLocator.loadCoach,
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
        chooseAccountType: (_) => const ChooseAccountTypeScreen(),
        coaches: (_) => CoachesScreen(
              controller: CoachesController(ServiceLocator.loadCoaches),
            ),
        // The card passes the coach it was built from, so his page shows him
        // and not the reference coach.
        coachProfile: (context) {
          final args = ModalRoute.of(context)?.settings.arguments;
          if (args is CoachProfileArgs) {
            return CoachProfileScreen(
              coach: args.coach,
              name: args.name,
              photoAsset: args.photoAsset,
              onSubscribe: () => Navigator.of(context).pushNamed(memberships),
            );
          }
          return CoachProfileScreen(
            coach: args is Coach ? args : null,
            onSubscribe: () => Navigator.of(context).pushNamed(memberships),
          );
        },
        becomeCoach: (context) => CoachApplicationFlow(
              submitApplication: ServiceLocator.submitCoachApplication,
              uploadDocument: ServiceLocator.uploadCoachDocument,
              notifications: ServiceLocator.notificationPresenter,
              // An application is not a coach account: the admin approves first,
              // so the end of the flow is the sign-in screen, not the dashboard.
              onDone: () => unawaited(
                  Navigator.of(context).pushReplacementNamed(signIn)),
            ),
        auth: (context) {
          final type = AccountType.parse(
              ModalRoute.of(context)?.settings.arguments as String?);
          return AuthScreen(
            accountType: type,
            controller: _authController(),
            onSignedUp: (chosen) => unawaited(Navigator.of(context).pushReplacementNamed(
              chosen == AccountType.coach ? becomeCoach : questionnaire,
            )),
            onSignedIn: () => unawaited(_afterSignIn(context)),
          );
        },
        signIn: (context) => SignInScreen(
              controller: _authController(),
              onSignedIn: () => unawaited(Navigator.of(context).pushReplacementNamed(home)),
              // A new person picks client or coach first, then lands on the
              // register form with that choice; the fork is not lost.
              onRegister: () => unawaited(
                  Navigator.of(context).pushReplacementNamed(chooseAccountType)),
            ),
        register: (context) {
          // The fork he picked on the previous screen arrives as an argument.
          final type = AccountType.parse(
              ModalRoute.of(context)?.settings.arguments as String?);
          return RegisterScreen(
            controller: _authController(),
            accountType: type,
            onSignedUp: () => unawaited(Navigator.of(context).pushReplacementNamed(
              type == AccountType.coach ? becomeCoach : questionnaire,
            )),
            onGoToSignIn: () => unawaited(
                Navigator.of(context).pushReplacementNamed(signIn)),
          );
        },
        questionnaire: (context) => QuestionnaireFlow(
              controller: GoalProfileController(
                load: ServiceLocator.loadGoalProfile,
                save: ServiceLocator.saveGoalAnswers,
              ),
              onDone: () => unawaited(
                  Navigator.of(context).pushReplacementNamed(home)),
            ),
        profile: _profileScreen,
        // The announcer wraps home so the live feed runs while he is anywhere
        // on the main screen: the badge moves and the phone gets a line, not
        // just the badge.
        // One shell, one bar, five siblings: the client's root tabs swap in
        // place and each keeps its own state.
        home: (context) {
          final l = AppLocalizations.of(context);
          final bell = _notificationsController()..load();
          return RootShell(tabs: clientTabs(
            l: l,
            home: NotificationAnnouncer(
              controller: bell,
              presenter: ServiceLocator.notificationPresenter,
              child: HomeScreen(
                controller: HomeController(ServiceLocator.loadHomeOverview),
                notifications: bell,
                showTabBar: false,
                onNotifications: () =>
                    Navigator.of(context).pushNamed(notifications),
                // The two buttons on home name a destination, so they open it.
                onMessageCoach: () => Navigator.of(context).pushNamed(chat),
                onOpenToday: () => Navigator.of(context).pushNamed(sessionLog),
              ),
            ),
            plan: YourPlanScreen(
              controller: WeekPlanController(ServiceLocator.loadWeekPlan),
            ),
            progress: ProgressScreen(
              controller: ProgressController(ServiceLocator.loadProgress),
            ),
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
            profile: _profileScreen(context),
          ));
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
        yourPlan: (_) => YourPlanScreen(
              controller: WeekPlanController(ServiceLocator.loadWeekPlan),
            ),
        memberships: (_) => MembershipsScreen(
              controller: MembershipsController(
                ServiceLocator.loadMembershipOffers,
                upload: ServiceLocator.uploadMembershipReceipt,
                submit: ServiceLocator.submitMembershipRequest,
              ),
            ),
        // A client row opens that client: the row already had an onOpen hook
        // that nothing supplied, so tapping did nothing.
        coachClients: (context) => CoachClientsScreen(
              controller: CoachClientsController(ServiceLocator.loadMyClients),
              onOpen: (client) => Navigator.of(context).pushNamed(
                clientDetail,
                arguments: ClientProfile.fromClient(client),
              ),
            ),
        clientDetail: (context) {
          final args = ModalRoute.of(context)?.settings.arguments;
          final profile = args is ClientProfile
              ? args
              : ClientProfile.fromClient(
                  const CoachClient(id: 'demo-client', fullName: 'Omar Hassan'));
          return ClientDetailScreen(
            profile: profile,
            onAssign: () => Navigator.of(context).pushNamed(programWeek),
            onTargets: () => Navigator.of(context).pushNamed(
              targets,
              arguments: profile.name,
            ),
          );
        },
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
        programWeek: (_) => const ProgramWeekScreen(),
        workoutBuilder: (_) => const WorkoutBuilderScreen(),
        sessionLog: (_) => const SessionLogScreen(),
        // With onAddEntry the log is live: the add button opens the check-in
        // for the slot it was tapped on.
        mealLog: (context) => MealLogScreen(
              onAddEntry: (slot) => Navigator.of(context).pushNamed(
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
        coachPending: (context) => CoachPendingScreen(
              onBackToApp: () =>
                  Navigator.of(context).pushReplacementNamed(memberships),
            ),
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
