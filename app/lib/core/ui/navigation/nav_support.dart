// The builders the route table shares: the shell, the controllers, the gate
// decisions, and a re-export of every screen a route module needs.
//
// A route module imports this one file and gets the screens, the entities and
// the helpers together, so a module carries no import list of its own.

// The route each session decision opens on. One place, so the gate and the
// table cannot drift apart.

import 'dart:async';

import 'package:go_router/go_router.dart';

import '../../di/container.dart';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import '../../../core/error/app_exception.dart';
import '../../../core/session/session_decision_store.dart';
import '../../../features/auth/presentation/auth_cubit.dart';
import '../../../features/catalogue/presentation/screens/all_exercises_screen.dart';
import '../../../features/coaches/presentation/coaches_cubit.dart';
import '../../../features/coaches/presentation/screens/coaches_screen.dart';
import '../../../features/home/presentation/home_cubit.dart';
import '../../../features/home/presentation/screens/home_screen.dart';
import '../../../features/notifications/presentation/notifications_cubit.dart';
import '../../../features/notifications/presentation/widgets/notification_announcer.dart';
import '../../../features/plan/presentation/screens/your_plan_screen.dart';
import '../../../features/plan/presentation/week_plan_cubit.dart';
import '../../../features/profile/presentation/profile_cubit.dart';
import '../../../features/profile/presentation/screens/profile_menu_screen.dart';
import '../../../features/profile/presentation/screens/profile_screen.dart';
import '../../../features/progress/presentation/progress_cubit.dart';
import '../../../features/progress/presentation/screens/progress_screen.dart';
import '../../di/service_locator.dart';
import '../../session/session_gate.dart';
import 'args.dart';
import 'root_shell.dart';
import '../widgets/chat_bubble.dart';
import 'route_paths.dart';

export 'dart:async';

export 'package:flutter/foundation.dart';
export 'package:flutter/material.dart';
export 'package:gym_app/l10n/generated/app_localizations.dart';

export '../../../features/auth/presentation/auth_cubit.dart';
export '../../../features/auth/presentation/registration_cubit.dart';
export '../../../features/auth/presentation/screens/auth_screen.dart';
export '../../../features/auth/presentation/screens/register_screen.dart';
export '../../../features/auth/presentation/screens/reset_password_screen.dart';
export '../../../features/auth/presentation/screens/sign_in_screen.dart';
export '../../../features/auth/presentation/screens/verify_email_screen.dart';
export '../../../features/auth/presentation/signup_reason.dart';
export '../../../features/catalogue/presentation/screens/all_exercises_screen.dart';
export '../../../features/catalogue/presentation/screens/exercise_browse_screen.dart';
export '../../../features/chat/presentation/chat_thread_cubit.dart';
export '../../../features/chat/presentation/screens/chat_screen.dart';
export '../../../features/checkout/presentation/screens/checkout_screen.dart';
export '../../../features/coaches/domain/entities/coach.dart';
export '../../../features/coaches/presentation/coaches_cubit.dart';
export '../../../features/coaches/presentation/screens/coach_profile_screen.dart';
export '../../../features/coaches/presentation/screens/coaches_screen.dart';
export '../../../features/credits/presentation/screens/credits_screen.dart';
export '../../../features/form_check/presentation/form_check_send_cubit.dart';
export '../../../features/form_check/presentation/screens/form_check_screen.dart';
export '../../../features/home/presentation/home_cubit.dart';
export '../../../features/home/presentation/screens/home_screen.dart';
export '../../../features/meals/domain/entities/meal_entry.dart';
export '../../../features/meals/presentation/screens/meal_check_in_screen.dart';
export '../../../features/memberships/domain/entities/membership_plan.dart';
export '../../../features/memberships/presentation/screens/membership_detail_screen.dart';
export '../../../features/notifications/presentation/notifications_cubit.dart';
export '../../../features/notifications/presentation/screens/notifications_screen.dart';
export '../../../features/notifications/presentation/widgets/notification_announcer.dart';
export '../../../features/onboarding/domain/entities/goal_profile.dart';
export '../../../features/onboarding/presentation/goal_profile_cubit.dart';
export '../../../features/onboarding/presentation/questionnaire_flow.dart';
export '../../../features/onboarding/presentation/screens/journey_screens.dart';
export '../../../features/onboarding/presentation/screens/onboarding_screen.dart';
export '../../../features/onboarding/presentation/screens/splash_screen.dart';
export '../../../features/plan/presentation/screens/client_plan_screen.dart';
export '../../../features/plan/presentation/screens/your_plan_screen.dart';
export '../../../features/plan/presentation/week_plan_cubit.dart';
export '../../../features/profile/presentation/profile_cubit.dart';
export '../../../features/content/data/datasources/api_content_source.dart';
export '../../../features/content/presentation/screens/content_page_screen.dart';
export '../../../features/legal/presentation/screens/legal_document_screen.dart';
export '../../../features/profile/presentation/screens/profile_menu_screen.dart';
export '../../../features/support/presentation/screens/support_screen.dart';
export '../../../features/profile/presentation/screens/profile_screen.dart';
export '../../../features/progress/presentation/progress_cubit.dart';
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
      SessionDestination.clientStart => home,
      SessionDestination.unreachable => unreachable,
      SessionDestination.unexpected => unexpected,
    };

Future<void> afterSignIn(BuildContext context, {SessionGate? gate}) async {
  final decision = await (gate ?? ServiceLocator.sessionGate).decide();
  if (!context.mounted) return;
  // The router guards every screen that needs a session, and it reads the last
  // decision instead of asking again. A sign-in that left the splash's answer in
  // place would be walked straight back out to the walkthrough, so the new
  // answer is recorded before anything navigates.
  SessionScope.maybeOf(context)?.record(decision);
  // Nothing signed-out stays in the stack: back from the first screen closes
  // the app, it does not return to the sign-in form.
  context.go(routeForDecision(decision), extra: decision);
}

/// The bell and the list share one controller per screen, built from the
/// locator, so the badge and the rows cannot disagree.
/// One controller for as long as the screen that shows it lives.
///
/// The shell is rebuilt whenever anything above it changes: a home read lands,
/// a notification arrives, the router rebuilds its page. A controller built
/// inside that build is a brand new controller on every rebuild while the
/// screen's State is reused - so the screen then draws a controller that has
/// never loaded: an empty page, no spinner and no error. This widget builds the
/// controller once, in its own State, and keeps it until the screen goes away.
class StableController<C extends Cubit<dynamic>> extends StatefulWidget {
  const StableController({
    super.key,
    required this.create,
    required this.builder,
  });

  /// Builds the controller. Runs once per State, so a load started here is the
  /// only load the screen gets from its parent.
  final C Function() create;

  final Widget Function(BuildContext context, C controller) builder;

  @override
  State<StableController<C>> createState() => _StableControllerState<C>();
}

class _StableControllerState<C extends Cubit<dynamic>>
    extends State<StableController<C>> {
  late final C _controller = widget.create();

  @override
  void dispose() {
    unawaited(_controller.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _controller);
}

/// The grouped page the profile tab shows: who he is, the training screens,
/// the account screens, and the one row that ends the session. Every row opens
/// a screen the app ships.
Widget profileMenuScreen(BuildContext context) =>
    StableController<ProfileCubit>(
      create: () => ProfileCubit(
        loadCurrentUser: ServiceLocator.loadCurrentUser,
        loadOffers: ServiceLocator.loadMembershipOffers,
        avatarRepository: ServiceLocator.avatarRepository,
        updateProfile: ServiceLocator.updateProfile,
      )..load(),
      builder: (context, controller) => ProfileMenuScreen(
        controller: controller,
        onOpenInfo: () => context.push(profileInfo),
        onOpenTargets: () => context.push(targets),
        onOpenPushDay: () => context.push(pushDay),
        onOpenMeals: () => context.push(mealLog),
        onOpenExerciseBrowse: () => context.push(exerciseBrowse),
        onOpenFormCheck: () => context.push(formCheck),
        onOpenCredits: () => context.push(credits),
        onOpenCoachChat: () => context.push(chat),
        onOpenMembership: () => context.push(coaches),
        onOpenNotifications: () => context.push(notifications),
        onOpenSupport: () => context.push(support),
        onOpenTerms: () => context.push(terms),
        onOpenPrivacy: () => context.push(privacy),
        onOpenLicenses: () => context.push(licenses),
        onClearData: () async {
          // This device only: the session, the local choices and the cache. No
          // request goes to the server, because nothing there is his to wipe.
          await ServiceLocator.clearDeviceData();
          if (context.mounted) {
            context.go(onboarding);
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
            context.go(onboarding);
          }));
        },
        onSignOut: () async {
          await AuthCubit(signOut: ServiceLocator.signOut).signOut();
          if (context.mounted) {
            context.go(onboarding);
          }
        },
      ),
    );

Widget profileScreen(BuildContext context) => ProfileScreen(
      controller: ProfileCubit(
        loadCurrentUser: ServiceLocator.loadCurrentUser,
        loadOffers: ServiceLocator.loadMembershipOffers,
        avatarRepository: ServiceLocator.avatarRepository,
        updateProfile: ServiceLocator.updateProfile,
      ),
      onOpenFormCheck: () => context.push(formCheck),
      onSignOut: () async {
        await AuthCubit(signOut: ServiceLocator.signOut).signOut();
        if (context.mounted) {
          context.go(onboarding);
        }
      },
    );

/// The client's shell: six tabs, Home first, and it opens on Home.
Widget clientShell(
  BuildContext context, {
  required Widget home,
  required Widget coaches,
  int initialIndex = 0,
  required NotificationsCubit bell,
}) {
  final l = AppLocalizations.of(context);
  return RootShell(
    // The chat is one action, not a fifth place to be: it opens as a page
    // from the round button above the bar.
    floatingAction: ChatBubble(
      label: l.navChat,
      onTap: () => context.push(chat),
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
      // The plan is the page itself: no bar over it, and every card on it
      // opens the session it names.
      plan: StableController<WeekPlanCubit>(
        create: () => WeekPlanCubit(ServiceLocator.loadWeekPlan),
        builder: (context, controller) => YourPlanScreen(
          controller: controller,
          onOpenSession: (session) {
            final id = session.assignmentId;
            if (id == null || id.isEmpty) return;
            context.push(workoutDetail, extra: WorkoutArgs(id));
          },
          // The builder writes the plan the tab draws, so the week is read
          // again once it closes: a plan that was saved and is not on the tab
          // reads as a save that did not happen.
          onBuildOwn: () async {
            await context.push(ownPlanBuilder);
            await controller.load();
          },
          onOpenPrograms: () => context.push(programs),
        ),
      ),
      progress: StableController<ProgressCubit>(
        create: () => ProgressCubit(ServiceLocator.loadProgress),
        builder: (context, controller) =>
            ProgressScreen(controller: controller),
      ),
      // The library is the fourth tab, where the chat tab used to be, and it
      // reads the catalogue the same way its own route does.
      library: AllExercisesScreen(
        browse: ServiceLocator.browseCatalogue,
        favourites: ServiceLocator.favourites,
        filterValues: ServiceLocator.catalogueFilters,
            count: ServiceLocator.catalogueCount,
        // The catalogue row's own id travels with the page, the same argument
        // the library route passes: without it the movement has nothing to be
        // added to a session by, and the same page offered different actions
        // depending on which list opened it.
        onOpen: (exercise) => context.push(
          exerciseDetail,
          extra: ExerciseArgs(
            id: exercise.id,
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

/// The client's shell as a route sees it, with its three controllers owned by
/// this State instead of by the builder.
///
/// A route builder runs again whenever the router rebuilds - every navigation,
/// every redirect, every refresh - and each run used to hand the shell a new
/// home cubit, a new bell and a new directory cubit while the tabs' States were
/// reused. A tab then drew a controller that had never loaded: an empty page
/// with no spinner and no error. Built here, the controllers are created once
/// per route and kept until the route goes away.
class ClientShellRoute extends StatefulWidget {
  const ClientShellRoute({super.key, this.initialIndex = 0});

  /// Which tab opens. The profile menu opens the directory, so it passes 1.
  final int initialIndex;

  @override
  State<ClientShellRoute> createState() => _ClientShellRouteState();
}

class _ClientShellRouteState extends State<ClientShellRoute> {
  late final NotificationsCubit _bell = notificationsController()..load();
  late final HomeCubit _home = HomeCubit(ServiceLocator.loadHomeOverview);
  late final CoachesCubit _coaches = CoachesCubit(ServiceLocator.loadCoaches);

  @override
  void dispose() {
    unawaited(_bell.close());
    unawaited(_home.close());
    unawaited(_coaches.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => clientShell(
        context,
        bell: _bell,
        initialIndex: widget.initialIndex,
        home: clientHomeTab(context, controller: _home, bell: _bell),
        coaches: CoachesScreen(controller: _coaches),
      );
}

/// The Home tab itself: the dashboard. Both the home route and the coaches route
/// put this in the bar, so Home looks and behaves the same wherever the shell is
/// built.
Widget clientHomeTab(
  BuildContext context, {
  required HomeCubit controller,
  required NotificationsCubit bell,
}) =>
    HomeScreen(
      controller: controller,
      notifications: bell,
      showTabBar: false,
      onNotifications: () => context.push(notifications),
      onMessageCoach: () => context.push(chat),
      onOpenToday: (String assignmentId) async {
        await context.push(workoutDetail, extra: assignmentId);
        // A finished session changes the ring and the streak.
        await controller.load();
      },
      onOpenCoaches: () async {
        await context.push(coaches);
        await controller.load();
      },
    );

NotificationsCubit notificationsController() =>
    NotificationsCubit(repository: ServiceLocator.notificationsRepository);

/// One controller for the auth routes, built from the locator.
AuthCubit authCubit() => appContainer<AuthCubit>();
