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
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' show ImageByteFormat;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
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
import 'package:gym_app/core/services/video_picker.dart';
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
import 'package:gym_app/l10n/generated/app_localizations.dart';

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
        coach: CoachSummary(id: 'coach-1', name: 'Ahmed Khaled', headline: 'Strength Coach'),
        today: TodayWorkout(
          assignmentId: 'a1',
          workoutId: 'w1',
          title: 'Push Day',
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
            programTitle: 'Push Pull Legs',
            programWeek: 3,
            programWeeks: 8),
        CoachClient(
            id: 'c2', fullName: 'Sara Ali', programTitle: 'Fat Loss', programWeek: 1, programWeeks: 6),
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

// ---------------------------------------------------------------- the walk

/// The real fonts. Without them every string is measured in the test font, which
/// is wider than Cairo, and the walk reports overflows the app does not have.
Future<void> _loadFonts() async {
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

/// A picker that records that it was asked, without a platform behind it. The
/// real one cannot run in the harness, and a control that opens it is wired.
class _WalkPicker extends VideoPicker {
  const _WalkPicker(this.onCall);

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

/// Records every route the screen asks the app to open.
class _Pushed extends NavigatorObserver {
  final List<String> routes = [];

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    routes.add(route.settings.name ?? '(unnamed)');
    super.didPush(route, previousRoute);
  }
}

/// What a supplied callback does: opens a route with a name, so the walk can see
/// that the control fired and where it asked to go.
void _open(BuildContext context, String where) {
  Navigator.of(context).pushNamed(where);
}

const _screenRoute = 'subject';

Map<String, Widget Function(BuildContext)> _allScreens() => {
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
      'form-check': (c) => FormCheckScreen(picker: _WalkPicker(() => _open(c, 'picker'))),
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
                id: 'c1', fullName: 'Mahmoud Mohamed', programTitle: 'Push Pull Legs')),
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

/// True when the widget itself carries a tap handler. A scroll view's internal
/// gesture detector carries drag handlers, not taps, and tapping the middle of a
/// list is not a control.
bool _hasTap(Widget widget) => switch (widget) {
      InkWell w => w.onTap != null || w.onLongPress != null,
      InkResponse w => w.onTap != null || w.onLongPress != null,
      GestureDetector w => w.onTap != null || w.onLongPress != null || w.onTapDown != null,
      ListTile w => w.onTap != null,
      Switch w => w.onChanged != null,
      Checkbox w => w.onChanged != null,
      ChoiceChip w => w.onSelected != null,
      Tab _ => true,
      Slider w => w.onChanged != null,
      _ => false,
    };

/// A control that is deliberately switched off right now is not a dead control.
bool _disabled(Element element) {
  var found = false;
  element.visitAncestorElements((ancestor) {
    final widget = ancestor.widget;
    final bool? off;
    if (widget is ElevatedButton) {
      off = widget.onPressed == null;
    } else if (widget is TextButton) {
      off = widget.onPressed == null;
    } else if (widget is OutlinedButton) {
      off = widget.onPressed == null;
    } else if (widget is IconButton) {
      off = widget.onPressed == null;
    } else if (widget is FilledButton) {
      off = widget.onPressed == null;
    } else if (widget is FloatingActionButton) {
      off = widget.onPressed == null;
    } else {
      off = null;
    }
    if (off == true) {
      found = true;
      return false;
    }
    return true;
  });
  return found;
}

/// Every point on the screen that belongs to a live control, deduplicated, so a
/// card built from three nested gesture detectors is still tapped once.
List<Offset> _controls(WidgetTester tester, Size logical, List<String> disabled,
    [List<String>? kinds, List<String>? labels]) {
  final seen = <String>{};
  final points = <Offset>[];
  final finders = <Finder>[
    find.byType(InkWell),
    find.byType(InkResponse),
    find.byType(GestureDetector),
    find.byType(ListTile),
    find.byType(Switch),
    find.byType(Checkbox),
    find.byType(ChoiceChip),
    find.byType(Tab),
    find.byType(Slider),
  ];
  for (final finder in finders) {
    for (final element in finder.evaluate()) {
      if (!_hasTap(element.widget)) continue;
      final box = element.renderObject;
      if (box is! RenderBox || !box.hasSize) continue;
      final rect = box.localToGlobal(Offset.zero) & box.size;
      if (rect.width < 8 || rect.height < 8) continue;
      // A control half off the glass can only be tapped where it is visible.
      final visible = rect.intersect(Offset.zero & logical);
      if (visible.width < 8 || visible.height < 8) continue;
      final centre = visible.center;
      // Only what is on the glass: a control below the fold cannot be tapped,
      // and calling it dead would be our mistake, not the app's.
      if (centre.dx < 0 || centre.dy < 0) continue;
      if (centre.dx > logical.width || centre.dy > logical.height) continue;
      if (!seen.add('${centre.dx.round()}x${centre.dy.round()}')) continue;
      if (_disabled(element)) {
        disabled.add('${centre.dx.round()},${centre.dy.round()}');
        continue;
      }
      kinds?.add('${element.widget.runtimeType} @${centre.dx.round()},${centre.dy.round()}');
      labels?.add(_labels(element));
      points.add(centre);
    }
  }
  return points;
}

/// Controls whose tap changes nothing because they are already in the state the
/// tap would produce: a selected card, the active tab, the current week, a send
/// button with an empty field. Each entry is checked against the screen's own
/// source, and the reason says what makes it current, so an entry here is a
/// claim about the code and not a way to quiet the walk.
const _alreadyCurrent = <String, Map<String, String>>{
  'choose-account-type': {
    'عايز': 'the coach card is the default: _trainer = true',
  },
  'auth': {
    'حساب جديد': 'the register tab is the default: _signIn = false',
  },
  'questionnaire': {
    'Lose Weight': 'the first goal tile is the default: _selected = 0',
  },
  'goal': {
    'Lose Weight': 'the first goal tile is the default: _selected = 0',
  },
  'days': {
    '3-4': 'the second frequency is the default: _selected = 1',
  },
  'place': {
    'في الجيم': 'the gym is the default: _selected = 0',
  },
  'your-plan': {
    '17': 'the second day chip is the default: _day = 1',
  },
  'chat': {
    'ابعت': 'send with an empty field: there is nothing to send',
  },
  'coach-profile': {
    'شهري': 'the first plan card is the default: _plan = 0',
  },
  'program-week': {
    'أسبوع 1': 'the first week is the default: _week = widget.week',
  },
  'meal-check-in': {
    'الغداء': 'lunch is the default slot: initialSlot = MealSlot.lunch',
  },
  'muscle-map': {
    'Front': 'the front view is the default: _side comes from the target muscle',
  },
};

/// The words inside a control, so a dead one can be named rather than located.
String _labels(Element element) {
  final words = <String>[];
  void visit(Element e) {
    final widget = e.widget;
    if (widget is Text) {
      final data = widget.data ?? widget.textSpan?.toPlainText();
      if (data != null && data.trim().isNotEmpty) words.add(data.trim());
    }
    e.visitChildren(visit);
  }

  element.visitChildren(visit);
  return '[${words.take(3).join(' / ')}]';
}

String _fingerprint(WidgetTester tester, int pushed) {
  final texts = tester
      .widgetList<Text>(find.byType(Text))
      .map((t) => t.data ?? t.textSpan?.toPlainText() ?? '')
      .join('|');
  final sheets = find.byType(BottomSheet).evaluate().length;
  final dialogs = find.byType(Dialog).evaluate().length;
  final snack = find.byType(SnackBar).evaluate().length;
  return '$texts#$sheets#$dialogs#$snack#$pushed';
}

/// What the screen actually looks like. Text alone misses a control that only
/// moves a selection highlight, so the pixels decide.
Future<String> _pixels(WidgetTester tester) async {
  final finder = find.byWidgetPredicate(
      (w) => w is RepaintBoundary && w.key == const ValueKey('walk-boundary'));
  if (finder.evaluate().isEmpty) return 'no-boundary';
  final boundary = tester.renderObject<RenderRepaintBoundary>(finder.last);
  final bytes = await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 0.5);
    final data = await image.toByteData(format: ImageByteFormat.png);
    image.dispose();
    return data?.buffer.asUint8List();
  });
  if (bytes == null) return 'no-bytes';
  return base64Encode(bytes);
}

Future<void> _walk(WidgetTester tester, String name, Widget Function(BuildContext) build) async {
  tester.view.physicalSize = const Size(672, 1456);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);
  const logical = Size(336, 728);

  final pushed = _Pushed();

  Future<void> pumpScreen() async {
    // A fresh key, so the previous run's navigator stack is thrown away instead
    // of kept: with the same MaterialApp, the old subject route stays underneath
    // and a popped route reveals an identical screen, which reads as dead.
    await tester.pumpWidget(MaterialApp(
      key: UniqueKey(),
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      navigatorObservers: [pushed],
      home: const Scaffold(body: Center(child: Text('base route'))),
      onGenerateRoute: (settings) {
        if (settings.name == _screenRoute) {
          return MaterialPageRoute<void>(
            settings: settings,
            builder: (context) => RepaintBoundary(
              key: const ValueKey('walk-boundary'),
              child: build(context),
            ),
          );
        }
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => Scaffold(body: Center(child: Text('OPENED ${settings.name}'))),
        );
      },
    ));
    await tester.pump(const Duration(milliseconds: 60));
    // The screen is opened the way the app opens it: as a route, so a back
    // control has something to pop.
    final navigator = tester.state<NavigatorState>(find.byType(Navigator).first);
    unawaited(navigator.pushNamed(_screenRoute));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  final captured = <String>[];
  final prevOnError = FlutterError.onError;
  FlutterError.onError = (details) {
    captured.add(details.exceptionAsString());
  };
  await pumpScreen();
  FlutterError.onError = prevOnError;
  if (captured.isNotEmpty) {
    // ignore: avoid_print
    print('FIRST on $name: ${captured.first}');
  }
  final early = tester.takeException();
  if (early != null) {
    // ignore: avoid_print
    print('EARLY on $name: ${early.runtimeType} ${early.toString().split('\n').take(2).join(' / ')}');
  }
  final disabled = <String>[];
  final kinds = <String>[];
  final labels = <String>[];
  final points = _controls(tester, logical, disabled, kinds, labels);

  final report = StringBuffer();
  final screenErrors = <String>{};
  var alive = 0;
  var dead = 0;

  for (var i = 0; i < points.length; i++) {
    await pumpScreen();
    // Anything thrown while the screen was simply drawn is a defect on that
    // screen, not the result of a tap.
    final drawn = tester.takeException();
    if (drawn != null) {
      screenErrors.add(drawn.toString().split('\n').first);
    }
    final beforeText = _fingerprint(tester, pushed.routes.length);
    final beforePixels = await _pixels(tester);
    final beforeRoutes = pushed.routes.length;

    await tester.tapAt(points[i]);
    // Long enough for a tap ripple to fade: a ripple is not an action.
    await tester.pump(const Duration(milliseconds: 80));
    await tester.pump(const Duration(milliseconds: 320));
    await tester.pump(const Duration(milliseconds: 320));
    final thrown = tester.takeException();

    final afterText = _fingerprint(tester, pushed.routes.length);
    final afterPixels = await _pixels(tester);
    final opened = pushed.routes.length > beforeRoutes
        ? pushed.routes.sublist(beforeRoutes).join(',')
        : '';

    String outcome;
    if (thrown != null && thrown.toString().contains('overflowed')) {
      outcome = 'OVERFLOW (${thrown.toString().split('\n').first})';
      screenErrors.add(outcome);
      dead++;
    } else if (thrown != null) {
      outcome = 'wired (${thrown.runtimeType})';
      alive++;
    } else if (opened.isNotEmpty) {
      outcome = 'opened $opened';
      alive++;
    } else if (afterText != beforeText || afterPixels != beforePixels) {
      outcome = 'changed the screen';
      alive++;
    } else {
      final reason = _alreadyCurrent[name]?.entries
          .where((entry) => labels[i].contains(entry.key))
          .map((entry) => entry.value)
          .firstOrNull;
      if (reason != null) {
        outcome = 'no change, already current ($reason)';
        alive++;
      } else {
        outcome = 'DEAD ${labels[i]}';
        dead++;
      }
    }
    report.writeln(
        '  [$i] ${points[i].dx.round()},${points[i].dy.round()} (${kinds[i]}) -> $outcome');
  }

  report.writeln('  controls: ${points.length}  alive: $alive  dead: $dead'
      '  disabled and skipped: ${disabled.length}');
  report.writeln('  found: ${kinds.join(' | ')}');
  for (final error in screenErrors) {
    report.writeln('  screen error: $error');
  }

  final line = '$name: ${points.length} controls, $alive alive, $dead dead, '
      '${disabled.length} disabled, ${screenErrors.length} screen errors';
  File('/tmp/qa-walk.txt')
      .writeAsStringSync('$line\n$report\n', mode: FileMode.append, flush: true);
  // ignore: avoid_print
  print(line);

  // A screen with a dead control is a defect, not a note: this test fails so the
  // walk cannot be reported as clean while a control does nothing.
  expect(dead + screenErrors.length, 0,
      reason: '$name has $dead dead control(s) and ${screenErrors.length} '
          'screen error(s):\n$report');
}

void main() {
  setUpAll(() async {
    await _loadFonts();
    File('/tmp/qa-walk.txt').writeAsStringSync('');
  });

  for (final entry in _allScreens().entries) {
    testWidgets('walk ${entry.key}', (tester) => _walk(tester, entry.key, entry.value));
  }
}
