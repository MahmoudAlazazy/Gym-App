import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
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
import 'package:gym_app/features/chat/presentation/screens/chat_screen.dart';
import 'package:gym_app/features/coach_clients/domain/entities/coach_client.dart';
import 'package:gym_app/features/coach_clients/domain/repositories/coach_clients_repository.dart';
import 'package:gym_app/features/coach_clients/domain/usecases/load_my_clients.dart';
import 'package:gym_app/features/coach_clients/presentation/coach_clients_controller.dart';
import 'package:gym_app/features/coach_clients/presentation/screens/coach_clients_screen.dart';
import 'package:gym_app/features/coach_onboarding/domain/entities/coach_application.dart';
import 'package:gym_app/features/coach_onboarding/domain/repositories/coach_application_repository.dart';
import 'package:gym_app/features/coach_onboarding/domain/usecases/load_my_coach_application.dart';
import 'package:gym_app/features/coach_onboarding/presentation/coach_application_flow.dart';
import 'package:gym_app/features/coaches/domain/entities/coach.dart';
import 'package:gym_app/features/coaches/domain/repositories/coach_directory_repository.dart';
import 'package:gym_app/features/coaches/domain/usecases/load_coaches.dart';
import 'package:gym_app/features/coaches/presentation/coaches_controller.dart';
import 'package:gym_app/features/coaches/presentation/screens/coach_profile_screen.dart';
import 'package:gym_app/features/coaches/presentation/screens/coaches_screen.dart';
import 'package:gym_app/features/form_check/presentation/screens/form_check_screen.dart';
import 'package:gym_app/features/home/domain/entities/home_overview.dart';
import 'package:gym_app/features/home/domain/repositories/home_repository.dart';
import 'package:gym_app/features/home/domain/usecases/load_home_overview.dart';
import 'package:gym_app/features/home/presentation/home_controller.dart';
import 'package:gym_app/features/home/presentation/screens/home_screen.dart';
import 'package:gym_app/features/memberships/domain/entities/membership_plan.dart';
import 'package:gym_app/features/memberships/domain/repositories/membership_repository.dart';
import 'package:gym_app/features/memberships/domain/usecases/load_membership_offers.dart';
import 'package:gym_app/features/memberships/presentation/memberships_controller.dart';
import 'package:gym_app/features/memberships/presentation/screens/memberships_screen.dart';
import 'package:gym_app/features/notifications/data/datasources/notifications_gateway.dart';
import 'package:gym_app/features/notifications/data/repositories/notifications_repository_impl.dart';
import 'package:gym_app/features/notifications/presentation/notifications_controller.dart';
import 'package:gym_app/features/notifications/presentation/screens/notifications_screen.dart';
import 'package:gym_app/features/onboarding/presentation/questionnaire_flow.dart';
import 'package:gym_app/features/onboarding/presentation/screens/onboarding_screen.dart';
import 'package:gym_app/features/onboarding/presentation/screens/splash_screen.dart';
import 'package:gym_app/features/plan/presentation/screens/your_plan_screen.dart';
import 'package:gym_app/features/profile/domain/repositories/avatar_repository.dart';
import 'package:gym_app/features/profile/presentation/profile_controller.dart';
import 'package:gym_app/features/profile/presentation/screens/profile_screen.dart';
import 'package:gym_app/features/progress/presentation/screens/progress_screen.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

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

Future<void> _shoot(WidgetTester tester, String name, Widget screen) async {
  // 3x device pixel ratio for the same 336x800 logical phone: at deck size a
  // one-pixel hamza or madda in a 2x capture disappears, so every capture that
  // can go into the deck is rendered at 3x.
  tester.view.physicalSize = const Size(1008, 2400);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.dark,
    locale: const Locale('ar'),
    supportedLocales: const [Locale('en'), Locale('ar')],
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: screen,
  ));
  await tester.pump();
  // Decode every image on the screen before the capture: a golden taken before
  // the bytes land shows a black hole where the photo is.
  await tester.runAsync(() async {
    for (final element in find.byType(Image).evaluate()) {
      await precacheImage((element.widget as Image).image, element);
    }
  });
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pump(const Duration(milliseconds: 250));
  await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/tour-$name.png'));
}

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
        fullName: 'أحمد خالد',
        email: 'ahmed@example.com',
        phone: '01023117751',
        country: 'Egypt',
        specialities: ['Strength', 'Conditioning'],
        yearsExperience: 8,
        verificationPath: 'user/id.pdf',
        status: CoachApplicationStatus.approved,
      );

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _Directory implements CoachDirectoryRepository {
  @override
  Future<List<Coach>> listed({String? query, String? specialty, int limit = 50}) async =>
      const [
        Coach(
          id: 'coach-1',
          headline: 'قوة وتجهيز بدني',
          displayName: 'أحمد خالد',
          specialty: 'قوة',
          yearsExperience: 8,
          rating: 4.9,
          reviewsCount: 42,
          priceMinor: 129900,
        ),
        Coach(
          id: 'coach-2',
          headline: 'خسارة دهون',
          displayName: 'سارة علي',
          specialty: 'خسارة دهون',
          yearsExperience: 5,
          rating: 4.7,
          reviewsCount: 18,
          priceMinor: 89900,
        ),
      ];

  @override
  Future<Coach?> byId(String id) async =>
      (await listed()).firstWhere((c) => c.id == id);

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
        coachName: 'أحمد خالد',
        active: ActiveMembership(
          planName: 'Pro',
          priceMinor: 129900,
          intervalMonths: 3,
          status: 'active',
          coachName: 'أحمد خالد',
        ),
      );

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _Home implements HomeRepository {
  @override
  Future<HomeOverview> load({required DateTime today}) async => const HomeOverview(
        firstName: 'Mahmoud',
        coach: CoachSummary(id: 'coach-1', name: 'أحمد خالد', headline: 'مدرب قوة'),
        today: TodayWorkout(
          assignmentId: 'a1',
          workoutId: 'w1',
          title: 'يوم دفع',
          durationMinutes: 45,
          exerciseCount: 4,
        ),
        progress: WeeklyProgress(
          completedDays: 4,
          targetDays: 5,
          streakDays: 12,
          caloriesKcal: 420,
        ),
      );
}

class _Clients implements CoachClientsRepository {
  @override
  Future<List<CoachClient>> myClients() async => const [
        CoachClient(id: 'c1', fullName: 'Mahmoud Mohamed', programTitle: 'دفع وسحب وأرجل', programWeek: 3, programWeeks: 8),
        CoachClient(id: 'c2', fullName: 'Sara Ali', programTitle: 'خسارة دهون', programWeek: 1, programWeeks: 6),
      ];

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _Notifications implements NotificationsGateway {
  _Notifications(this.rows);
  final List<Map<String, dynamic>> rows;

  @override
  Future<List<Map<String, dynamic>>> selectRows() async => rows;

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

class _Failing implements NotificationsGateway {
  @override
  Future<List<Map<String, dynamic>>> selectRows() async =>
      throw StateError('connection refused');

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
        fullName: coach ? 'أحمد خالد' : 'Mahmoud Mohamed',
        phone: '01023117751',
      ))),
      loadMyApplication: LoadMyCoachApplication(_Applications()),
      loadCoach: LoadCoach(_Directory()),
      loadOffers: LoadMembershipOffers(_Memberships()),
      avatarRepository: _Avatars(),
    );

Map<String, dynamic> _row(String id, String kind, {String? body, String? readAt}) => {
      'id': id,
      'kind': kind,
      'title': null,
      'body': body,
      'application_id': null,
      'subscription_id': null,
      'read_at': readAt,
      'created_at': '2026-12-14T06:0${id}Z',
    };

void main() {
  setUpAll(_loadFonts);

  // --- signed out
  testWidgets('splash', (t) => _shoot(t, 'client-splash', const SplashScreen()));
  testWidgets('onboarding', (t) => _shoot(t, 'client-onboarding', const OnboardingScreen()));
  testWidgets('account type',
      (t) => _shoot(t, 'client-account-type', const ChooseAccountTypeScreen()));
  testWidgets('register',
      (t) => _shoot(t, 'client-register', const RegisterScreen(accountType: AccountType.client)));
  testWidgets('sign in', (t) => _shoot(t, 'client-sign-in', const SignInScreen()));
  testWidgets('auth',
      (t) => _shoot(t, 'client-auth', const AuthScreen(accountType: AccountType.client)));

  // --- client
  testWidgets('questionnaire',
      (t) => _shoot(t, 'client-questionnaire', const QuestionnaireFlow()));
  testWidgets('home', (tester) async {
    final controller = HomeController(LoadHomeOverview(_Home()));
    await controller.load();
    await _shoot(tester, 'client-home', HomeScreen(controller: controller));
  });
  testWidgets('your plan', (t) => _shoot(t, 'client-your-plan', const YourPlanScreen()));
  testWidgets('progress', (t) => _shoot(t, 'client-progress', const ProgressScreen()));
  testWidgets('chat', (t) => _shoot(t, 'client-chat', const ChatScreen()));
  testWidgets('profile', (tester) async {
    final controller = _profile(coach: false);
    await controller.load();
    await _shoot(tester, 'client-profile', ProfileScreen(controller: controller));
  });
  testWidgets('memberships', (tester) async {
    final controller = MembershipsController(LoadMembershipOffers(_Memberships()));
    await controller.load();
    await _shoot(tester, 'client-memberships', MembershipsScreen(controller: controller));
  });
  testWidgets('form check', (t) => _shoot(t, 'client-form-check', const FormCheckScreen()));
  testWidgets('notifications', (tester) async {
    final controller = NotificationsController(
        repository: NotificationsRepositoryImpl(_Notifications([
      _row('1', 'announcement', body: 'الجيم هيتقفل يوم الخميس الساعة 10 بالليل.'),
      _row('2', 'application_approved'),
      _row('3', 'subscription_rejected', body: 'الصورة مش واضحة، ابعت واحدة تانية.', readAt: '2026-12-13T09:00:00Z'),
    ])));
    await controller.load();
    await _shoot(tester, 'client-notifications', NotificationsScreen(controller: controller));
  });
  testWidgets('notifications empty', (tester) async {
    final controller = NotificationsController(
        repository: NotificationsRepositoryImpl(_Notifications(const [])));
    await controller.load();
    await _shoot(tester, 'client-notifications-empty', NotificationsScreen(controller: controller));
  });
  testWidgets('notifications failed', (tester) async {
    final controller =
        NotificationsController(repository: NotificationsRepositoryImpl(_Failing()));
    await controller.load();
    await _shoot(tester, 'client-notifications-failed', NotificationsScreen(controller: controller));
  });
  testWidgets('coaches', (tester) async {
    final controller = CoachesController(LoadCoaches(_Directory()));
    await controller.load();
    await _shoot(tester, 'client-coaches', CoachesScreen(controller: controller));
  });
  testWidgets('coach profile',
      (t) => _shoot(
          t,
          'client-coach-profile',
          const CoachProfileScreen(
              name: 'أحمد خالد',
              photoAsset: 'assets/images/coach1.jpg',
              // A real review count behind the 4.9. The header read (0).
              coach: Coach(
                id: 'coach-1',
                headline: 'مدرب قوة',
                displayName: 'أحمد خالد',
                specialty: 'قوة',
                yearsExperience: 8,
                rating: 4.9,
                reviewsCount: 128,
                priceMinor: 129900,
              ))));
  testWidgets('become a coach',
      (t) => _shoot(t, 'client-become-coach', const CoachApplicationFlow(submitApplication: null)));

  // --- coach
  testWidgets('coach home', (tester) async {
    final controller = HomeController(LoadHomeOverview(_Home()));
    await controller.load();
    await _shoot(tester, 'coach-home', HomeScreen(controller: controller));
  });
  testWidgets('coach profile', (tester) async {
    final controller = _profile(coach: true);
    await controller.load();
    await _shoot(tester, 'coach-profile', ProfileScreen(controller: controller));
  });
  testWidgets('coach clients', (tester) async {
    final controller = CoachClientsController(LoadMyClients(_Clients()));
    await controller.load();
    await _shoot(tester, 'coach-clients', CoachClientsScreen(controller: controller));
  });
}
