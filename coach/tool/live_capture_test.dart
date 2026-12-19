// The coach app's screens rendered from the live API, not from demo rows.
//
//   flutter test --no-pub tool/live_capture_test.dart --update-goldens
//
// The token is the demo coach's, read from /tmp/coach_tok.txt, and every row in
// these pictures came back from https://fitclub-api-9nnt.onrender.com during the
// run. A picture from this file is evidence; a picture from the demo backend is
// not, and the two are never mixed.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fit_club_coach/core/network/api_client.dart';
import 'package:fit_club_coach/core/network/token_store.dart';
import 'package:fit_club_coach/core/ui/theme/app_theme.dart';
import 'package:fit_club_coach/features/chat/data/api_chat_repository.dart';
import 'package:fit_club_coach/features/chat/presentation/conversations_cubit.dart';
import 'package:fit_club_coach/features/chat/presentation/chat_thread_cubit.dart';
import 'package:fit_club_coach/features/chat/presentation/screens/chat_thread_screen.dart';
import 'package:fit_club_coach/features/chat/presentation/screens/conversations_screen.dart';
import 'package:fit_club_coach/features/auth/data/api_coach_repository.dart';
import 'package:fit_club_coach/features/auth/presentation/session_controller.dart';
import 'package:fit_club_coach/features/clients/data/api_clients_repository.dart';
import 'package:fit_club_coach/features/form_checks/data/api_form_checks_repository.dart';
import 'package:fit_club_coach/features/form_checks/presentation/form_checks_controller.dart';
import 'package:fit_club_coach/features/form_checks/presentation/screens/form_checks_screen.dart';
import 'package:fit_club_coach/features/memberships/data/api_memberships_repository.dart';
import 'package:fit_club_coach/features/memberships/presentation/memberships_controller.dart';
import 'package:fit_club_coach/features/memberships/presentation/screens/memberships_screen.dart';
import 'package:fit_club_coach/features/memberships/presentation/screens/plans_screen.dart';
import 'package:fit_club_coach/features/profile/presentation/profile_controller.dart';
import 'package:fit_club_coach/features/profile/presentation/screens/profile_screen.dart';
import 'package:fit_club_coach/features/home/data/api_home_source.dart';
import 'package:fit_club_coach/features/home/presentation/home_controller.dart';
import 'package:fit_club_coach/features/home/presentation/screens/home_screen.dart';
import 'package:fit_club_coach/features/meals/data/api_meals_repository.dart' as meals_repo;
import 'package:fit_club_coach/features/sessions/data/api_assignments_repository.dart';
import 'package:fit_club_coach/features/clients/presentation/clients_controller.dart';
import 'package:fit_club_coach/features/clients/presentation/screens/client_detail_screen.dart';
import 'package:fit_club_coach/features/clients/presentation/screens/clients_screen.dart';
import 'package:fit_club_coach/features/meals/data/api_meals_repository.dart';
import 'package:fit_club_coach/features/meals/presentation/meals_controller.dart';
import 'package:fit_club_coach/features/meals/presentation/screens/meal_library_screen.dart';
import 'package:fit_club_coach/core/di/app_scope.dart';
import 'package:fit_club_coach/features/auth/presentation/screens/awaiting_approval_screen.dart';
import 'package:fit_club_coach/features/auth/presentation/screens/splash_screen.dart';
import 'package:fit_club_coach/features/coach_onboarding/presentation/screens/coach_registration_screen.dart';
import 'package:fit_club_coach/features/nutrition/api_nutrition_repository.dart';
import 'package:fit_club_coach/features/nutrition/nutrition_plan.dart';
import 'package:fit_club_coach/features/nutrition/nutrition_plan_screen.dart';
import 'package:fit_club_coach/l10n/generated/app_localizations.dart';

import '../test/support/material_icon_font.dart';

const String _base = 'https://fitclub-api-9nnt.onrender.com';

class _Store implements TokenStore {
  _Store(this.token);

  final String token;

  @override
  Future<String?> readAccessToken() async => token;

  @override
  Future<String?> readRefreshToken() async => null;

  @override
  Future<void> save({required String accessToken, required String refreshToken}) async {}

  @override
  Future<void> clear() async {}
}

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
  await load('Cairo', [
    'assets/fonts/Cairo-400.ttf',
    'assets/fonts/Cairo-600.ttf',
    'assets/fonts/Cairo-700.ttf',
  ]);
  await load('BarlowCondensed', [
    'assets/fonts/BarlowCondensed-700.ttf',
    'assets/fonts/BarlowCondensed-800.ttf',
    'assets/fonts/BarlowCondensed-700-italic.ttf',
    'assets/fonts/BarlowCondensed-800-italic.ttf',
  ]);
  final iconFile = materialIconFont();
  if (iconFile != null) {
    final bytes = await iconFile.readAsBytes();
    final loader = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.view(bytes.buffer)));
    await loader.load();
  }
}

Future<void> _shoot(WidgetTester tester, String name, Widget screen) async {
  tester.view.physicalSize = const Size(672, 1456);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.dark,
    locale: const Locale('ar'),
    supportedLocales: const [Locale('en'), Locale('ar')],
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: screen,
  ));
  await tester.pumpAndSettle();
  await expectLater(
      find.byType(MaterialApp), matchesGoldenFile('goldens/live/$name.png'));
  // The screens keep a clock running (a countdown, a poll); the tree goes away
  // here so the next test starts from nothing.
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(minutes: 2));
}

Future<List<dynamic>> liveClientsFor(WidgetTester tester) async {
  final token = File('/tmp/coach_tok.txt').readAsStringSync().trim();
  final controller = ClientsController(
      ApiClientsRepository(ApiClient(tokenStore: _Store(token), baseUrl: _base)));
  await tester.runAsync(() => controller.load());
  expect(controller.clients, isNotEmpty, reason: 'live directory came back');
  return controller.clients;
}

void main() {
  late String token;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    // The test binding answers every request with a 400 unless the override is
    // lifted; these pictures are worth nothing without the real server.
    HttpOverrides.global = null;
    await _loadFonts();
    token = File('/tmp/coach_tok.txt').readAsStringSync().trim();
    expect(token, isNotEmpty, reason: 'the coach token must be on disk');
  });

  ApiClient api() => ApiClient(tokenStore: _Store(token), baseUrl: _base);

  testWidgets('clients, live', (tester) async {
    final controller = ClientsController(ApiClientsRepository(api()));
    await tester.runAsync(() => controller.load());
    expect(controller.clients, isNotEmpty, reason: 'live directory came back');
    await _shoot(tester, 'clients', ClientsScreen(controller: controller));
  });

  testWidgets('client detail, live', (tester) async {
    final repo = ApiClientsRepository(api());
    final list = ClientsController(repo);
    await tester.runAsync(() => list.load());
    expect(list.clients, isNotEmpty);
    final id = list.clients.first.id;
    final detail = ClientDetailController(repo, id);
    await tester.runAsync(() => detail.load());
    expect(detail.detail, isNotNull, reason: 'live detail came back');
    await _shoot(tester, 'client-detail',
        ClientDetailScreen(clientId: id, controller: detail));
  });

  testWidgets('home, live', (tester) async {
    final session = SessionController(ApiCoachRepository(api: api(), tokens: _Store(token)));
    await tester.runAsync(() => session.restore());
    expect(session.profile, isNotNull, reason: 'live profile came back');
    final home = HomeController(
      clients: ApiClientsRepository(api()),
      assignments: ApiAssignmentsRepository(api()),
      meals: meals_repo.ApiMealsRepository(api()),
      apiHome: ApiHomeSource(api()),
    );
    await tester.runAsync(() => home.load());
    // The dashboard's shortcuts read the scope for the routes they push, so it
    // needs one above it. Nothing is fetched through it here: the rows in the
    // picture came from the controller above.
    await _shoot(
        tester,
        'home',
        AppScope.live(null,
            child: HomeScreen(controller: home, session: session)));
  });

  testWidgets('conversations, live', (tester) async {
    final controller = ConversationsCubit(ApiChatRepository(api()));
    await tester.runAsync(() => controller.load());
    await _shoot(
        tester, 'conversations', ConversationsScreen(controller: controller));
  });

  testWidgets('chat thread, live', (tester) async {
    final repo = ApiChatRepository(api());
    final list = ConversationsCubit(repo);
    await tester.runAsync(() => list.load());
    expect(list.state.conversations, isNotEmpty, reason: 'live threads came back');
    final first = list.state.conversations.first;
    final thread = ChatThreadCubit(repo,
        clientId: first.clientId, clientName: first.name);
    await tester.runAsync(() => thread.load());
    await _shoot(
        tester,
        'chat-thread',
        ChatThreadScreen(
            clientId: first.clientId,
            clientName: first.name,
            controller: thread));
  });

  testWidgets('plans, live', (tester) async {
    final controller = MembershipsController(ApiMembershipsRepository(api()));
    await tester.runAsync(() => controller.loadPlans());
    await _shoot(tester, 'plans', PlansScreen(controller: controller));
  });

  testWidgets('memberships, live', (tester) async {
    final controller = MembershipsController(ApiMembershipsRepository(api()));
    await tester.runAsync(() => controller.loadMemberships());
    await _shoot(
        tester, 'memberships', MembershipsScreen(controller: controller));
  });

  testWidgets('form checks, live', (tester) async {
    final controller = FormChecksController(ApiFormChecksRepository(api()));
    await tester.runAsync(() => controller.load());
    await _shoot(
        tester, 'form-checks', FormChecksScreen(controller: controller));
  });

  testWidgets('profile, live', (tester) async {
    final session = SessionController(ApiCoachRepository(api: api(), tokens: _Store(token)));
    await tester.runAsync(() => session.restore());
    expect(session.profile, isNotNull);
    await _shoot(tester, 'profile',
        ProfileScreen(controller: ProfileController(session), session: session));
  });

  testWidgets('nutrition plan, live', (tester) async {
    final clients = await liveClientsFor(tester);
    final first = clients.first;
    // The screen fetches in initState, and a widget test's clock is fake: a real
    // socket never finishes there, so the screen would be photographed showing
    // its retry state. The plan is read from the live API here, inside
    // runAsync, and handed to the screen through the repository it already
    // takes - the same rows, the same screen, one fetch earlier.
    final live = ApiNutritionRepository(api());
    final plan = await tester.runAsync(() => live.forClient(first.id));
    expect(plan, isNotNull, reason: 'the live API returned a plan for this client');
    await _shoot(
        tester,
        'nutrition-plan',
        NutritionPlanScreen(
          clientId: first.id,
          clientName: first.fullName ?? '',
          repository: _LoadedNutrition(api(), plan),
        ));
  });

  testWidgets('splash, live', (tester) async {
    await _shoot(tester, 'splash', const SplashScreen());
  });

  testWidgets('registration, live', (tester) async {
    await _shoot(tester, 'registration', const CoachRegistrationScreen());
  });

  testWidgets('awaiting approval, live', (tester) async {
    final session = SessionController(
        ApiCoachRepository(api: api(), tokens: _Store(token)));
    await tester.runAsync(() => session.restore());
    await _shoot(tester, 'awaiting', AwaitingApprovalScreen(session: session));
  });

  testWidgets('meal library, live', (tester) async {
    final controller = MealsController(ApiMealsRepository(api()));
    await tester.runAsync(() => controller.load());
    await _shoot(tester, 'meal-library', MealLibraryScreen(controller: controller));
  });
}

/// The live repository with one plan already in hand.
///
/// Only [ApiNutritionRepository.forClient] is answered from the plan read
/// before the widget was built; everything else still goes to the live API, so
/// a food search in the screen is the real one.
class _LoadedNutrition extends ApiNutritionRepository {
  _LoadedNutrition(super.api, this.plan);

  final NutritionPlan? plan;

  @override
  Future<NutritionPlan?> forClient(String clientId) async => plan;
}
