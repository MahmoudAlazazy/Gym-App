// The tap walk: every screen file, every control on it, tapped one at a time.
//
// Each screen is opened as a route on top of a base route, the way the app opens
// it, so a back control has something to pop. Every callback the screen takes is
// supplied with one that opens a named route, so a control that fires its
// callback is proven alive and the destination it asked for is written down.
//
// A control counts as alive when the tap does something observable: it opens a
// route (recorded by name), it changes what the screen shows, it opens a sheet or
// a dialog, or it calls a platform picker. A control that leaves the screen
// exactly as it was is written down as dead, with the screen it is on.
//
// The walk runs in the harness on seeded rows with the platform plugins absent,
// so a MissingPluginException counts as proof a control is wired, not as a
// failure. It is not a device run.

import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gym_app/core/services/video_picker.dart';
import 'package:gym_app/features/auth/domain/entities/account_type.dart';
import 'package:gym_app/features/auth/domain/entities/app_user.dart';
import 'package:gym_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:gym_app/features/auth/domain/usecases/auth_usecases.dart';
import 'package:gym_app/features/auth/presentation/screens/auth_screen.dart';
import 'package:gym_app/features/auth/presentation/screens/choose_account_type_screen.dart';
import 'package:gym_app/features/auth/presentation/screens/register_screen.dart';
import 'package:gym_app/features/auth/presentation/screens/sign_in_screen.dart';
import 'package:gym_app/features/catalogue/presentation/screens/exercise_browse_screen.dart';
import 'package:gym_app/features/chat/presentation/screens/chat_screen.dart';
import 'package:gym_app/features/checkout/presentation/screens/checkout_screen.dart';
import 'package:gym_app/features/coach_clients/domain/entities/coach_client.dart';
import 'package:gym_app/features/coach_clients/domain/repositories/coach_clients_repository.dart';
import 'package:gym_app/features/coach_clients/domain/usecases/load_my_clients.dart';
import 'package:gym_app/features/coach_clients/presentation/coach_clients_controller.dart';
import 'package:gym_app/features/coach_clients/presentation/screens/client_detail_screen.dart';
import 'package:gym_app/features/coach_clients/presentation/screens/coach_clients_screen.dart';
import 'package:gym_app/features/coach_onboarding/domain/entities/coach_application.dart';
import 'package:gym_app/features/coach_onboarding/domain/repositories/coach_application_repository.dart';
import 'package:gym_app/features/coach_onboarding/domain/usecases/load_my_coach_application.dart';
import 'package:gym_app/features/coach_onboarding/presentation/coach_application_flow.dart';
import 'package:gym_app/features/coach_onboarding/presentation/screens/become_coach_screen.dart';
import 'package:gym_app/features/coach_onboarding/presentation/screens/coach_registration_screen.dart';
import 'package:gym_app/features/coach_onboarding/presentation/screens/coach_registration_success_screen.dart';
import 'package:gym_app/features/coaches/domain/entities/coach.dart';
import 'package:gym_app/features/coaches/domain/repositories/coach_directory_repository.dart';
import 'package:gym_app/features/coaches/domain/usecases/load_coaches.dart';
import 'package:gym_app/features/coaches/presentation/coaches_controller.dart';
import 'package:gym_app/features/coaches/presentation/screens/coach_profile_screen.dart';
import 'package:gym_app/features/coaches/presentation/screens/coaches_screen.dart';
import 'package:gym_app/features/credits/presentation/screens/credits_screen.dart';
import 'package:gym_app/features/form_check/presentation/screens/form_check_screen.dart';
import 'package:gym_app/features/home/domain/entities/home_overview.dart';
import 'package:gym_app/features/home/domain/repositories/home_repository.dart';
import 'package:gym_app/features/home/domain/usecases/load_home_overview.dart';
import 'package:gym_app/features/home/presentation/home_controller.dart';
import 'package:gym_app/features/home/presentation/screens/home_screen.dart';
import 'package:gym_app/features/meals/presentation/screens/meal_check_in_screen.dart';
import 'package:gym_app/features/meals/presentation/screens/meal_log_screen.dart';
import 'package:gym_app/features/memberships/domain/entities/membership_plan.dart';
import 'package:gym_app/features/memberships/domain/repositories/membership_repository.dart';
import 'package:gym_app/features/memberships/domain/usecases/load_membership_offers.dart';
import 'package:gym_app/features/memberships/presentation/memberships_controller.dart';
import 'package:gym_app/features/memberships/presentation/screens/membership_confirmation_screen.dart';
import 'package:gym_app/features/memberships/presentation/screens/memberships_screen.dart';
import 'package:gym_app/features/notifications/data/datasources/notifications_gateway.dart';
import 'package:gym_app/features/notifications/data/repositories/notifications_repository_impl.dart';
import 'package:gym_app/features/notifications/presentation/notifications_controller.dart';
import 'package:gym_app/features/notifications/presentation/screens/notifications_screen.dart';
import 'package:gym_app/features/onboarding/domain/entities/goal_profile.dart';
import 'package:gym_app/features/onboarding/presentation/questionnaire_flow.dart';
import 'package:gym_app/features/onboarding/presentation/screens/days_screen.dart';
import 'package:gym_app/features/onboarding/presentation/screens/goal_screen.dart';
import 'package:gym_app/features/onboarding/presentation/screens/injuries_screen.dart';
import 'package:gym_app/features/onboarding/presentation/screens/onboarding_screen.dart';
import 'package:gym_app/features/onboarding/presentation/screens/place_screen.dart';
import 'package:gym_app/features/onboarding/presentation/screens/splash_screen.dart';
import 'package:gym_app/features/plan/presentation/screens/client_plan_screen.dart';
import 'package:gym_app/features/plan/presentation/screens/your_plan_screen.dart';
import 'package:gym_app/features/profile/domain/repositories/avatar_repository.dart';
import 'package:gym_app/features/profile/presentation/profile_controller.dart';
import 'package:gym_app/features/profile/presentation/screens/profile_screen.dart';
import 'package:gym_app/features/progress/presentation/screens/progress_screen.dart';
import 'package:gym_app/features/targets/domain/entities/nutrition_target.dart';
import 'package:gym_app/features/targets/domain/target_calculator.dart';
import 'package:gym_app/features/targets/presentation/screens/targets_screen.dart';
import 'package:gym_app/features/workouts/presentation/screens/exercise_detail_screen.dart';
import 'package:gym_app/features/workouts/presentation/screens/exercise_picker_screen.dart';
import 'package:gym_app/features/workouts/presentation/screens/muscle_map_screen.dart';
import 'package:gym_app/features/workouts/presentation/screens/program_week_screen.dart';
import 'package:gym_app/features/workouts/presentation/screens/push_day_screen.dart';
import 'package:gym_app/features/workouts/presentation/screens/session_log_screen.dart';
import 'package:gym_app/features/workouts/presentation/screens/workout_builder_screen.dart';
import 'package:gym_app/features/workouts/presentation/screens/workout_plan_screen.dart';

// ---------------------------------------------------------------- fixtures

class _Auth implements AuthRepository {
  _Auth(this.user);
  final AppUser user;

  @override
  Future<AppUser?> currentUser() async => user;

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _Applications implements CoachApplicationRepository {
  @override
  Future<CoachApplication?> mine() async => const CoachApplication(
        fullName: 'Ahmed Khaled',
        email: 'ahmed@example.com',
        phone: '01023117751',
        country: 'Egypt',
        specialities: ['Strength'],
        yearsExperience: 8,
        verificationPath: 'user/id.pdf',
        status: CoachApplicationStatus.approved,
      );

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _Directory implements CoachDirectoryRepository {
  @override
  Future<List<Coach>> listed({String? query, String? specialty, int limit = 50}) async => const [
        Coach(
          id: 'coach-1',
          headline: 'Strength and conditioning',
          displayName: 'Ahmed Khaled',
          specialty: 'Strength',
          yearsExperience: 8,
          rating: 4.9,
          reviewsCount: 42,
          priceMinor: 129900,
        ),
        Coach(
          id: 'coach-2',
          headline: 'Fat loss',
          displayName: 'Sara Ali',
          specialty: 'Fat Loss',
          yearsExperience: 5,
          rating: 4.7,
          reviewsCount: 18,
          priceMinor: 89900,
        ),
      ];

  @override
  Future<Coach?> byId(String id) async => (await listed()).firstWhere((c) => c.id == id);

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _Memberships implements MembershipRepository {
  @override
  Future<MembershipOffers> load() async => const MembershipOffers(
        plans: [
          MembershipPlan(
              id: 'p1', coachId: 'coach-1', name: 'Basic', priceMinor: 59900, intervalMonths: 1),
          MembershipPlan(
              id: 'p2', coachId: 'coach-1', name: 'Pro', priceMinor: 129900, intervalMonths: 3),
        ],
        coachName: 'Ahmed Khaled',
        active: ActiveMembership(
          planName: 'Pro',
          priceMinor: 129900,
          intervalMonths: 3,
          status: 'active',
          coachName: 'Ahmed Khaled',
        ),
      );

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _Home implements HomeRepository {
  @override
  Future<HomeOverview> load({required DateTime today}) async => const HomeOverview(
        firstName: 'Mahmoud',
        coach: CoachSummary(id: 'coach-1', name: 'Ahmed Khaled', headline: 'مدرب قوة'),
        today: TodayWorkout(
          assignmentId: 'a1',
          workoutId: 'w1',
          title: 'يوم دفع',
          durationMinutes: 45,
          exerciseCount: 4,
        ),
        progress: WeeklyProgress(completedDays: 4, targetDays: 5, streakDays: 12, caloriesKcal: 420),
      );
}

class _Clients implements CoachClientsRepository {
  @override
  Future<List<CoachClient>> myClients() async => const [
        CoachClient(
            id: 'c1',
            fullName: 'Mahmoud Mohamed',
            programTitle: 'دفع وسحب وأرجل',
            programWeek: 3,
            programWeeks: 8),
        CoachClient(
            id: 'c2', fullName: 'Sara Ali', programTitle: 'خسارة دهون', programWeek: 1, programWeeks: 6),
      ];

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _Notifications implements NotificationsGateway {
  @override
  Future<List<Map<String, dynamic>>> selectRows() async => [
        {
          'id': '1',
          'kind': 'announcement',
          'title': null,
          'body': 'الجيم هيتقفل يوم الخميس.',
          'application_id': null,
          'subscription_id': null,
          'read_at': null,
          'created_at': '2026-12-14T06:01Z',
        },
        {
          'id': '2',
          'kind': 'application_approved',
          'title': null,
          'body': null,
          'application_id': null,
          'subscription_id': null,
          'read_at': '2026-12-13T09:00:00Z',
          'created_at': '2026-12-14T06:02Z',
        },
      ];

  @override
  Stream<List<Map<String, dynamic>>> watchRows() => const Stream.empty();

  @override
  Future<void> updateReadAt(String id, DateTime at) async {}

  @override
  Future<void> upsertDeviceToken(
      {required String userId, required String token, required String platform}) async {}

  @override
  Future<void> deleteDeviceToken(String token) async {}
}

class _Avatars implements AvatarRepository {
  @override
  Future<String> upload({required Uint8List bytes, required String extension}) async =>
      'https://example.test/avatar.jpg';

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

ProfileController _profile({required bool coach}) => ProfileController(
      loadCurrentUser: LoadCurrentUser(_Auth(AppUser(
        id: coach ? 'coach-1' : 'client-1',
        role: coach ? UserRole.coach : UserRole.client,
        fullName: coach ? 'Ahmed Khaled' : 'Mahmoud Mohamed',
        phone: '01023117751',
      ))),
      loadMyApplication: LoadMyCoachApplication(_Applications()),
      loadCoach: LoadCoach(_Directory()),
      loadOffers: LoadMembershipOffers(_Memberships()),
      avatarRepository: _Avatars(),
    );

const _plan = MembershipPlan(
    id: 'p2', coachId: 'coach-1', name: 'Pro', priceMinor: 129900, intervalMonths: 3);

// ---------------------------------------------------------------- screens

/// Opens a named route. The harnesses give every callback one of these, so a
/// control that fires its callback is proven wired and the destination it asked
/// for is recorded.
void _open(BuildContext context, String where) {
  Navigator.of(context).pushNamed(where);
}

/// The route name the screen under test is opened under.
const screenRoute = 'subject';

/// A picker that records that it was asked, without a platform behind it. The
/// real one cannot run in the harness, and a control that opens it is wired.
class WalkPicker extends VideoPicker {
  const WalkPicker(this.onCall);

  final void Function() onCall;

  @override
  Future<PickedClip?> browse() async {
    onCall();
    return null;
  }

  @override
  Future<PickedClip?> record() async {
    onCall();
    return null;
  }
}

/// The fonts the app ships. Without them every string is measured in the test
/// font, which is wider than Cairo, and a harness invents overflows.
Future<void> loadFonts() async {
  Future<void> load(String family, List<String> assets) async {
    final loader = FontLoader(family);
    for (final asset in assets) {
      loader.addFont(rootBundle.load(asset));
    }
    await loader.load();
  }

  await load('Inter', [
    'assets/fonts/Inter-400.ttf',
    'assets/fonts/Inter-500.ttf',
    'assets/fonts/Inter-600.ttf',
    'assets/fonts/Inter-700.ttf',
  ]);
  final iconFile = File(
      '/tmp/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (iconFile.existsSync()) {
    final bytes = await iconFile.readAsBytes();
    final iconLoader = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.view(bytes.buffer)));
    await iconLoader.load();
  }
  await load('BarlowCondensed', [
    'assets/fonts/BarlowCondensed-700.ttf',
    'assets/fonts/BarlowCondensed-800.ttf',
  ]);
  await load('Cairo', [
    'assets/fonts/Cairo-400.ttf',
    'assets/fonts/Cairo-600.ttf',
    'assets/fonts/Cairo-700.ttf',
  ]);
}

/// Records every route a screen asks the app to open.
class RouteRecorder extends NavigatorObserver {
  final List<String> routes = [];

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    routes.add(route.settings.name ?? '(unnamed)');
    super.didPush(route, previousRoute);
  }
}

Map<String, Widget Function(BuildContext)> allScreens() => {
      'splash': (_) => const SplashScreen(),
      'onboarding': (c) => OnboardingScreen(onSkip: () => _open(c, 'skip')),
      'choose-account-type': (_) => const ChooseAccountTypeScreen(),
      'auth': (c) => AuthScreen(
            accountType: AccountType.client,
            onSignedUp: (_) => _open(c, 'signed-up'),
            onSignedIn: () => _open(c, 'signed-in'),
          ),
      'register': (c) => RegisterScreen(
            accountType: AccountType.client,
            onSignedUp: () => _open(c, 'signed-up'),
            onGoToSignIn: () => _open(c, 'sign-in'),
          ),
      'sign-in': (c) => SignInScreen(
            onSignedIn: () => _open(c, 'signed-in'),
            onRegister: () => _open(c, 'register'),
          ),
      'questionnaire': (c) => QuestionnaireFlow(onDone: () => _open(c, 'done')),
      'goal': (c) => GoalScreen(onNext: () => _open(c, 'next')),
      'days': (c) => DaysScreen(onNext: () => _open(c, 'next')),
      'place': (c) => PlaceScreen(onNext: () => _open(c, 'next')),
      'injuries': (c) => InjuriesScreen(onFinish: () => _open(c, 'finish')),
      'home': (c) => HomeScreen(
            controller: HomeController(LoadHomeOverview(_Home())),
            onTab: (_) => _open(c, 'tab'),
            onNotifications: () => _open(c, 'notifications'),
            onMessageCoach: () => _open(c, 'chat'),
            onOpenToday: () => _open(c, 'session-log'),
          ),
      'your-plan': (_) => const YourPlanScreen(),
      'progress': (_) => const ProgressScreen(),
      'chat': (c) => ChatScreen(onCheckInMeal: () => _open(c, 'meal-check-in')),
      'profile': (c) => ProfileScreen(
            controller: _profile(coach: false),
            onOpenMemberships: () => _open(c, 'memberships'),
            onOpenFormCheck: () => _open(c, 'form-check'),
            onSignOut: () async {
              _open(c, 'signed-out');
            },
          ),
      'notifications': (_) => NotificationsScreen(
          controller: NotificationsController(repository: NotificationsRepositoryImpl(_Notifications()))),
      'coaches': (_) => CoachesScreen(controller: CoachesController(LoadCoaches(_Directory()))),
      'coach-profile': (c) => CoachProfileScreen(
            name: 'أحمد خالد',
            photoAsset: 'assets/images/coach1.jpg',
            onSubscribe: () => _open(c, 'memberships'),
          ),
      'become-coach': (c) => BecomeCoachScreen(
            onRegister: () => _open(c, 'register'),
            onLogin: () => _open(c, 'sign-in'),
          ),
      'coach-application': (c) =>
          CoachApplicationFlow(submitApplication: null, onDone: () => _open(c, 'done')),
      'coach-registration': (c) => CoachRegistrationScreen(
            onSubmit: (_) => _open(c, 'submitted'),
            onPickDocument: () async {
              _open(c, 'pick-document');
              return null;
            },
          ),
      'coach-registration-success': (c) =>
          CoachRegistrationSuccessScreen(onGoToDashboard: () => _open(c, 'dashboard')),
      'memberships': (_) =>
          MembershipsScreen(controller: MembershipsController(LoadMembershipOffers(_Memberships()))),
      'membership-confirmation': (c) => MembershipConfirmationScreen(
            plan: _plan,
            onPickDocument: () async {
              _open(c, 'pick-document');
              return null;
            },
            onUploadReceipt: (_) async => 'user/receipt.jpg',
            onSubmit: (_) async => _open(c, 'submitted'),
            onSaved: () async {},
          ),
      'checkout': (_) => const CheckoutScreen(plan: _plan),
      'credits': (_) => const CreditsScreen(),
      'form-check': (c) => FormCheckScreen(picker: WalkPicker(() => _open(c, 'picker'))),
      'exercise-browse': (c) => ExerciseBrowseScreen(onOpen: (_) => _open(c, 'exercise')),
      'exercise-detail': (_) => const ExerciseDetailScreen(name: 'Bench Press'),
      'exercise-picker': (c) => ExercisePickerScreen(onDone: (_) => _open(c, 'picked')),
      'muscle-map': (_) =>
          const MuscleMapScreen(exerciseName: 'Bench Press', targetMuscle: 'Chest'),
      'program-week': (c) => ProgramWeekScreen(
            onAssign: () => _open(c, 'assign'),
            onAssignRequested: (_) => _open(c, 'assign-requested'),
          ),
      'push-day': (_) => const PushDayScreen(),
      'workout-plan': (_) => const WorkoutPlanScreen(),
      'workout-builder': (c) => WorkoutBuilderScreen(
            onAddExercises: () => _open(c, 'add-exercises'),
            onSave: (_, __) => _open(c, 'saved'),
          ),
      'session-log': (c) => SessionLogScreen(onFinish: () => _open(c, 'finished')),
      'client-plan': (c) => ClientPlanScreen(
            sessions: const [],
            onOpenSession: (_) => _open(c, 'session'),
          ),
      'client-detail': (c) => ClientDetailScreen(
            onAssign: () => _open(c, 'assign'),
            profile: ClientProfile.fromClient(const CoachClient(
                id: 'c1', fullName: 'Mahmoud Mohamed', programTitle: 'دفع وسحب وأرجل')),
          ),
      'coach-clients': (c) => CoachClientsScreen(
            controller: CoachClientsController(LoadMyClients(_Clients())),
            onOpen: (_) => _open(c, 'client'),
          ),
      'targets': (c) => TargetsScreen(
            clientName: 'Mahmoud Mohamed',
            suggestion: TargetCalculator.suggest(
              weightKg: 78.5,
              goal: FitnessGoal.buildMuscle,
              daysPerWeek: 4,
            ),
            onApprove: (kcal, protein, carb, fat) async {
              _open(c, 'approved');
              return NutritionTarget(
                id: 't1',
                energyKcal: kcal,
                proteinG: protein,
                carbG: fat,
                fatG: fat,
                source: 'coach',
              );
            },
          ),
      'meal-log': (_) => const MealLogScreen(),
      'meal-check-in': (c) => MealCheckInScreen(
            onPickPhoto: () => _open(c, 'pick-photo'),
            onSend: (_) => _open(c, 'send'),
          ),
    };

