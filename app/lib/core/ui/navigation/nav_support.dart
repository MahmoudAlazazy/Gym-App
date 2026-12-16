// The builders the route table shares: the shell, the controllers, the gate
// decisions, and a re-export of every screen a route module needs.
//
// A route module imports this one file and gets the screens, the entities and
// the helpers together, so a module carries no import list of its own.

// The route each session decision opens on. One place, so the gate and the
// table cannot drift apart.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import '../../../core/error/app_exception.dart';
import '../../../features/auth/presentation/auth_controller.dart';
import '../../../features/catalogue/presentation/screens/all_exercises_screen.dart';
import '../../../features/home/presentation/home_controller.dart';
import '../../../features/home/presentation/screens/home_screen.dart';
import '../../../features/notifications/presentation/notifications_controller.dart';
import '../../../features/notifications/presentation/widgets/notification_announcer.dart';
import '../../../features/plan/presentation/screens/your_plan_screen.dart';
import '../../../features/plan/presentation/week_plan_controller.dart';
import '../../../features/profile/presentation/profile_controller.dart';
import '../../../features/profile/presentation/screens/profile_menu_screen.dart';
import '../../../features/profile/presentation/screens/profile_screen.dart';
import '../../../features/progress/presentation/progress_controller.dart';
import '../../../features/progress/presentation/screens/progress_screen.dart';
import '../../di/service_locator.dart';
import '../../session/session_gate.dart';
import 'args.dart';
import 'hosts/entry_bar_host.dart';
import 'root_shell.dart';
import '../widgets/chat_bubble.dart';
import 'route_paths.dart';

export 'dart:async';

export 'package:flutter/foundation.dart';
export 'package:flutter/material.dart';
export 'package:gym_app/l10n/generated/app_localizations.dart';

export '../../../features/auth/presentation/auth_controller.dart';
export '../../../features/auth/presentation/registration_controller.dart';
export '../../../features/auth/presentation/screens/auth_screen.dart';
export '../../../features/auth/presentation/screens/register_screen.dart';
export '../../../features/auth/presentation/screens/reset_password_screen.dart';
export '../../../features/auth/presentation/screens/sign_in_screen.dart';
export '../../../features/auth/presentation/screens/verify_email_screen.dart';
export '../../../features/auth/presentation/signup_reason.dart';
export '../../../features/catalogue/presentation/screens/all_exercises_screen.dart';
export '../../../features/catalogue/presentation/screens/exercise_browse_screen.dart';
export '../../../features/chat/presentation/chat_controller.dart';
export '../../../features/chat/presentation/screens/chat_screen.dart';
export '../../../features/checkout/presentation/screens/checkout_screen.dart';
export '../../../features/coaches/domain/entities/coach.dart';
export '../../../features/coaches/presentation/coaches_controller.dart';
export '../../../features/coaches/presentation/screens/coach_profile_screen.dart';
export '../../../features/coaches/presentation/screens/coaches_screen.dart';
export '../../../features/credits/presentation/screens/credits_screen.dart';
export '../../../features/form_check/presentation/form_check_send_controller.dart';
export '../../../features/form_check/presentation/screens/form_check_screen.dart';
export '../../../features/home/presentation/home_controller.dart';
export '../../../features/home/presentation/screens/home_screen.dart';
export '../../../features/home/presentation/screens/workout_home_screen.dart';
export '../../../features/meals/domain/entities/meal_entry.dart';
export '../../../features/meals/presentation/screens/meal_check_in_screen.dart';
export '../../../features/memberships/domain/entities/membership_plan.dart';
export '../../../features/memberships/presentation/screens/membership_detail_screen.dart';
export '../../../features/notifications/presentation/notifications_controller.dart';
export '../../../features/notifications/presentation/screens/notifications_screen.dart';
export '../../../features/notifications/presentation/widgets/notification_announcer.dart';
export '../../../features/onboarding/domain/entities/goal_profile.dart';
export '../../../features/onboarding/presentation/goal_profile_controller.dart';
export '../../../features/onboarding/presentation/questionnaire_flow.dart';
export '../../../features/onboarding/presentation/screens/journey_screens.dart';
export '../../../features/onboarding/presentation/screens/onboarding_screen.dart';
export '../../../features/onboarding/presentation/screens/splash_screen.dart';
export '../../../features/plan/presentation/screens/client_plan_screen.dart';
export '../../../features/plan/presentation/screens/your_plan_screen.dart';
export '../../../features/plan/presentation/week_plan_controller.dart';
export '../../../features/profile/presentation/profile_controller.dart';
export '../../../features/content/data/datasources/api_content_source.dart';
export '../../../features/content/presentation/screens/content_page_screen.dart';
export '../../../features/legal/presentation/screens/legal_document_screen.dart';
export '../../../features/profile/presentation/screens/profile_menu_screen.dart';
export '../../../features/support/presentation/screens/support_screen.dart';
export '../../../features/profile/presentation/screens/profile_screen.dart';
export '../../../features/progress/presentation/progress_controller.dart';
export '../../../features/progress/presentation/screens/progress_screen.dart';
export '../../../features/targets/domain/target_calculator.dart';
export '../../../features/targets/presentation/screens/targets_screen.dart';
export '../../../features/targets/presentation/targets_host.dart';
export '../../../features/catalogue/domain/entities/catalogue_exercise.dart';
export '../../../features/workouts/presentation/screens/exercise_picker_screen.dart';
export '../../../features/workouts/presentation/screens/own_plan_builder_screen.dart';
export '../../../features/workouts/presentation/screens/exercise_detail_screen.dart';
export '../../../features/workouts/presentation/screens/muscle_map_screen.dart';
export '../../../features/workouts/presentation/screens/push_day_screen.dart';
export '../../../features/workouts/presentation/screens/workout_builder_screen.dart';
export '../../../features/workouts/presentation/screens/workout_detail_screen.dart';
export '../../di/service_locator.dart';
export '../../session/session_gate.dart';
export '../navigation/session_screens.dart';
export 'args.dart';
export 'hosts/catalogue_picker_host.dart';
export 'hosts/entry_bar_host.dart';
export 'hosts/meal_log_host.dart';
export 'root_shell.dart';
export 'route_error_screen.dart';
export 'screen_index_screen.dart';

String routeForDecision(SessionDecision decision) =>
    switch (decision.destination) {
      SessionDestination.onboarding => onboarding,
      SessionDestination.clientQuestionnaire => questionnaire,
      SessionDestination.clientStart => coaches,
      SessionDestination.missingSchema => missingSchema,
    };

Future<void> afterSignIn(BuildContext context) async {
  final decision = await ServiceLocator.sessionGate.decide();
  if (!context.mounted) return;
  // Nothing signed-out stays in the stack: back from the coach list closes the
  // app, it does not return to the sign-in form.
  await Navigator.of(context).pushNamedAndRemoveUntil(
      routeForDecision(decision), (_) => false,
      arguments: decision);
}

/// The bell and the list share one controller per screen, built from the
/// locator, so the badge and the rows cannot disagree.
/// The grouped page the profile tab shows: who he is, the training screens,
/// the account screens, and the one row that ends the session. Every row opens
/// a screen the app ships.
Widget profileMenuScreen(BuildContext context) => ProfileMenuScreen(
      controller: ProfileController(
        loadCurrentUser: ServiceLocator.loadCurrentUser,
        loadOffers: ServiceLocator.loadMembershipOffers,
        avatarRepository: ServiceLocator.avatarRepository,
        updateProfile: ServiceLocator.updateProfile,
      )..load(),
      onOpenInfo: () => Navigator.of(context).pushNamed(profileInfo),
      onOpenTargets: () => Navigator.of(context).pushNamed(targets),
      onOpenPushDay: () => Navigator.of(context).pushNamed(pushDay),
      onOpenMeals: () => Navigator.of(context).pushNamed(mealLog),
      onOpenExerciseBrowse: () =>
          Navigator.of(context).pushNamed(exerciseBrowse),
      onOpenFormCheck: () => Navigator.of(context).pushNamed(formCheck),
      onOpenCredits: () => Navigator.of(context).pushNamed(credits),
      onOpenCoachChat: () => Navigator.of(context).pushNamed(chat),
      onOpenMembership: () => Navigator.of(context).pushNamed(coaches),
      onOpenNotifications: () => Navigator.of(context).pushNamed(notifications),
      onOpenSupport: () => Navigator.of(context).pushNamed(support),
      onOpenTerms: () => Navigator.of(context).pushNamed(terms),
      onOpenPrivacy: () => Navigator.of(context).pushNamed(privacy),
      onOpenLicenses: () => Navigator.of(context).pushNamed(licenses),
      onClearData: () async {
        // This device only: the session, the local choices and the cache. No
        // request goes to the server, because nothing there is his to wipe.
        await ServiceLocator.clearDeviceData();
        if (context.mounted) {
          unawaited(Navigator.of(context)
              .pushNamedAndRemoveUntil(onboarding, (_) => false));
        }
      },
      onDeleteAccount: ServiceLocator.deleteAccount == null
          ? null
          : (password) async {
              try {
                await ServiceLocator.deleteAccount!(password: password);
                return null;
              } on AppException catch (error) {
                return error.code ?? 'failed';
              } catch (_) {
                return 'failed';
              }
            },
      onAccountDeleted: () {
        // The account is gone, so there is nothing left to sign out of: drop
        // what the device kept and put the walkthrough back.
        unawaited(ServiceLocator.clearDeviceData().then((_) {
          if (!context.mounted) return;
          unawaited(Navigator.of(context)
              .pushNamedAndRemoveUntil(onboarding, (_) => false));
        }));
      },
      onSignOut: () async {
        await AuthController(signOut: ServiceLocator.signOut).signOut();
        if (context.mounted) {
          unawaited(Navigator.of(context)
              .pushNamedAndRemoveUntil(onboarding, (_) => false));
        }
      },
    );

Widget profileScreen(BuildContext context) => ProfileScreen(
      controller: ProfileController(
        loadCurrentUser: ServiceLocator.loadCurrentUser,
        loadOffers: ServiceLocator.loadMembershipOffers,
        avatarRepository: ServiceLocator.avatarRepository,
        updateProfile: ServiceLocator.updateProfile,
      ),
      onOpenFormCheck: () => Navigator.of(context).pushNamed(formCheck),
      onSignOut: () async {
        await AuthController(signOut: ServiceLocator.signOut).signOut();
        if (context.mounted) {
          unawaited(Navigator.of(context)
              .pushNamedAndRemoveUntil(onboarding, (_) => false));
        }
      },
    );

/// The client's shell. Home is the first tab, always; the coaches list is a tab
/// of its own next to it until he has a coach, so nothing takes Home's place in
/// the bar.
Widget clientShell(
  BuildContext context, {
  required Widget home,
  Widget? coaches,
  int initialIndex = 0,
  required NotificationsController bell,
}) {
  final l = AppLocalizations.of(context);
  return RootShell(
    // The chat is one action, not a fifth place to be: it opens as a page
    // from the round button above the bar.
    floatingAction: ChatBubble(
      label: l.navChat,
      onTap: () => Navigator.of(context).pushNamed(chat),
    ),
    initialIndex: initialIndex,
    tabs: clientTabs(
      l: l,
      home: NotificationAnnouncer(
        controller: bell,
        presenter: ServiceLocator.notificationPresenter,
        child: home,
      ),
      coaches: coaches,
      plan: EntryBarHost(
        entries: [
          NavEntry(AppLocalizations.of(context).navClientPlan,
              () => Navigator.of(context).pushNamed(clientPlan)),
        ],
        child: YourPlanScreen(
            controller: WeekPlanController(ServiceLocator.loadWeekPlan)),
      ),
      progress: ProgressScreen(
          controller: ProgressController(ServiceLocator.loadProgress)),
      // The library is the fourth tab, where the chat tab used to be, and it
      // reads the catalogue the same way its own route does.
      library: AllExercisesScreen(
        browse: ServiceLocator.browseCatalogue,
        favourites: ServiceLocator.favourites,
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
            mediaClipUrl: exercise.mediaClipUrl,
          ),
        ),
      ),
      // The profile tab is the grouped page; the details page sits behind
      // its first row.
      profile: profileMenuScreen(context),
    ),
  );
}

/// The Home tab itself: the dashboard, with the workout entries above it. Both
/// the home route and the coaches route put this in the bar, so Home looks and
/// behaves the same wherever the shell is built.
Widget clientHomeTab(
  BuildContext context, {
  required HomeController controller,
  required NotificationsController bell,
}) =>
    EntryBarHost(
      entries: [
        NavEntry(AppLocalizations.of(context).navWorkoutHome,
            () => Navigator.of(context).pushNamed(workoutHome)),
      ],
      child: HomeScreen(
        controller: controller,
        notifications: bell,
        showTabBar: false,
        onNotifications: () => Navigator.of(context).pushNamed(notifications),
        onMessageCoach: () => Navigator.of(context).pushNamed(chat),
        onOpenToday: (String assignmentId) async {
          await Navigator.of(context)
              .pushNamed(workoutDetail, arguments: assignmentId);
          // A finished session changes the ring and the streak.
          await controller.load();
        },
        onOpenCoaches: () async {
          await Navigator.of(context).pushNamed(coaches);
          await controller.load();
        },
      ),
    );

NotificationsController notificationsController() =>
    NotificationsController(repository: ServiceLocator.notificationsRepository);

/// One controller for the auth routes, built from the locator.
AuthController authController() => AuthController(
      loadCurrentUser: ServiceLocator.loadCurrentUser,
      signIn: ServiceLocator.signIn,
      signUp: ServiceLocator.signUp,
      signOut: ServiceLocator.signOut,
      verifyEmail: ServiceLocator.verifyEmail,
      resendVerification: ServiceLocator.resendVerification,
      forgotPassword: ServiceLocator.forgotPassword,
      resetPassword: ServiceLocator.resetPassword,
    );
