// Renders of the real screens against the live API, signed in as the seeded
// demo client. Not a golden baseline: a capture tool, run on demand.
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/network/api_cache.dart';
import 'package:gym_app/core/network/api_client.dart';
import 'package:gym_app/core/network/token_store.dart';
import 'package:gym_app/core/ui/navigation/root_shell.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/features/auth/data/datasources/auth_api_data_source.dart';
import 'package:gym_app/features/coaches/data/datasources/api_coach_data_source.dart';
import 'package:gym_app/features/coaches/data/repositories/coach_directory_repository_impl.dart';
import 'package:gym_app/features/coaches/domain/entities/coach.dart';
import 'package:gym_app/features/coaches/presentation/coaches_controller.dart';
import 'package:gym_app/features/coaches/domain/usecases/load_coaches.dart';
import 'package:gym_app/features/coaches/presentation/screens/coaches_screen.dart';
import 'package:gym_app/features/coaches/presentation/screens/coach_profile_screen.dart';
import 'package:gym_app/features/memberships/data/datasources/api_coach_plans_source.dart';
import 'package:gym_app/features/memberships/domain/entities/membership_plan.dart';
import 'package:gym_app/features/memberships/data/datasources/api_membership_data_source.dart';
import 'package:gym_app/features/memberships/data/repositories/membership_repository_impl.dart';
import 'package:gym_app/features/memberships/domain/usecases/load_membership_offers.dart';
import 'package:gym_app/features/memberships/presentation/memberships_controller.dart';
import 'package:gym_app/features/memberships/presentation/screens/membership_confirmation_screen.dart';
import 'package:gym_app/features/home/data/datasources/api_home_data_source.dart';
import 'package:gym_app/features/home/data/repositories/home_repository_impl.dart';
import 'package:gym_app/features/home/domain/usecases/load_home_overview.dart';
import 'package:gym_app/features/home/presentation/home_controller.dart';
import 'package:gym_app/features/home/presentation/screens/home_screen.dart';
import 'package:gym_app/features/workouts/data/datasources/api_workout_detail_source.dart';
import 'package:gym_app/features/workouts/presentation/screens/workout_detail_screen.dart';
import 'package:gym_app/features/workouts/presentation/screens/session_log_screen.dart';
import 'package:gym_app/features/workouts/domain/usecases/workout_usecases.dart';
import 'package:gym_app/core/result/result.dart';
import 'package:gym_app/features/workouts/domain/repositories/session_repository.dart';
import 'package:gym_app/features/workouts/data/datasources/api_session_source.dart';
import 'package:gym_app/features/plan/data/datasources/api_programme_source.dart';
import 'package:gym_app/features/plan/presentation/screens/programme_screen.dart';
import 'package:gym_app/features/home/presentation/screens/workout_home_screen.dart';
import 'package:gym_app/features/memberships/presentation/screens/memberships_screen.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

const _base = 'https://fitclub-api-9nnt.onrender.com';
const _clientEmail = 'demo.client1@fitclub-demo.test';
const _password = 'Demo!2026';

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
  ]);
  final iconFile = File('/tmp/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (iconFile.existsSync()) {
    final bytes = await iconFile.readAsBytes();
    final loader = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.view(bytes.buffer)));
    await loader.load();
  }
}

Future<void> _shoot(WidgetTester tester, String name, Widget screen,
    {String? tap, String? tapKey, double scroll = 0, String locale = 'en', bool settle = true,
    Future<void> Function()? prewarm}) async {
  tester.view.physicalSize = const Size(672, 1456);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.dark,
    locale: Locale(locale),
    supportedLocales: const [Locale('en'), Locale('ar')],
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: screen,
  ));
  // The hero photo comes off the network; give it a moment, never hang on it.
  await tester.runAsync(() async {
    for (final element in find.byType(Image).evaluate()) {
      final widget = element.widget as Image;
      await precacheImage(widget.image, element)
          .timeout(const Duration(seconds: 20), onTimeout: () {})
          .catchError((Object _) {});
    }
  });
  if (prewarm != null) {
    // A screen that loads in initState needs real time to finish its calls.
    await tester.runAsync(prewarm);
    await tester.pump();
  }
  // A screen with a live loading animation never settles; give it a fixed
  // pump instead of waiting for quiet that will not come.
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump(const Duration(milliseconds: 400));
  }
  if (scroll > 0) {
    await tester.drag(find.byType(SingleChildScrollView).first, Offset(0, -scroll));
    await tester.pumpAndSettle();
  }
  if (tapKey != null) {
    await tester.tap(find.byKey(ValueKey(tapKey)));
    await tester.pumpAndSettle();
  }
  if (tap != null) {
    await tester.tap(find.text(tap).first);
    await tester.pumpAndSettle();
  }
  await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/$name.png'));
}

void main() {

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    // The test binding fakes every HttpClient so no test reaches the network.
    // This file is a capture tool against the live API, so it puts the real one
    // back; nothing else in the suite is affected.
    HttpOverrides.global = null;
    await _loadFonts();
  });

  Future<_Live> loadLive(WidgetTester tester) async {
    final tokens = InMemoryTokenStore();
    final api = ApiClient(tokenStore: tokens, baseUrl: _base);
    late List<Coach> coaches;
    List<MembershipPlan> plans = const [];
    await tester.runAsync(() async {
      await AuthApiDataSource(api, tokens).signIn(email: _clientEmail, password: _password);
      coaches = await CoachDirectoryRepositoryImpl(ApiCoachDataSource(api)).listed(limit: 50);
    });
    final coach = coaches.firstWhere((c) => (c.displayName ?? '') == 'أحمد شوقي',
        orElse: () => coaches.first);
    plans = (await tester.runAsync(() => ApiCoachPlansSource(api).plansFor(coach.id))) ?? const [];
    return _Live(api: api, coaches: coaches, coach: coach, plans: plans);
  }

  testWidgets('live: the three coach-page shots', (tester) async {
    // Every network image answers with a bundled photo, so the captures show
    // the cards as a device draws them. Reset afterwards, or the framework
    // complains that a painting debug variable was left changed.
    final photo = File('assets/images/coach1.jpg').readAsBytesSync();
    debugNetworkImageHttpClientProvider = () => _FakeImageHttpClient(photo);

    final live = await loadLive(tester);
    expect(live.plans.length, 3);

    // What a client lands on the moment he signs in: the coaches list.
    final coachesController = CoachesController(
        LoadCoaches(CoachDirectoryRepositoryImpl(ApiCoachDataSource(live.api))));
    await tester.runAsync(coachesController.load);
    // In the shell, because the coaches list is the first tab after signing in
    // and the bar has to be under it.
    await _shoot(tester, 'live-coaches', _CoachesInShell(coachesController), settle: false);
    // The magnifier opens the search field over the list.
    await _shoot(tester, 'live-coaches-search', _CoachesInShell(coachesController),
        tapKey: 'coaches-search-toggle', settle: false);

    await _shoot(
        tester,
        'live-coach-profile',
        CoachProfileScreen(
            coach: live.coach,
            plans: live.plans,
            onSubscribe: (_) {},
            // The capture tool cannot reach the photo host over TLS; the same
            // photo the list draws stands in, so the hero is not an empty frame.
            photoAsset: 'assets/images/coach1.jpg'));

    await _shoot(tester, 'live-coach-profile-long',
        CoachProfileScreen(coach: live.coach, plans: live.plans, onSubscribe: (_) {}),
        tapKey: 'plan-${live.plans.last.id}');

    // The memberships screen for a client who already pays: his coach's tiers,
    // the one he is on outlined, next payment and status from the subscription.
    final controller = MembershipsController(
      LoadMembershipOffers(MembershipRepositoryImpl(ApiMembershipDataSource(live.api))),
      upload: null,
      submit: null,
    );
    await tester.runAsync(controller.load);
    await _shoot(
        tester,
        'live-memberships',
        MembershipsScreen(
            controller: controller,
            onMessageCoach: () {},
            // The harness cannot reach the photo host over TLS, so the golden
            // uses a photo bundled with the app - the same path the coach
            // profile's reference build takes.
            photoAsset: 'assets/images/coach1.jpg',
            onMenu: () {}));

    // The workout home: the session his coach assigned today, its exercises and
    // the muscles they train, with the week's dots.
    final home = HomeController(LoadHomeOverview(HomeRepositoryImpl(ApiHomeDataSource(CachedApiClient(live.api)))));
    await tester.runAsync(home.load);
    await _shoot(tester, 'live-workout-home',
        WorkoutHomeScreen(controller: home, onViewPlan: () {}, onOpenWorkout: () {}, onMenu: () {}));

    // The same two screens in Arabic: the switch has to still mirror them.
    await _shoot(
        tester,
        'live-memberships-ar',
        MembershipsScreen(
            controller: controller,
            onMessageCoach: () {},
            photoAsset: 'assets/images/coach1.jpg',
            onMenu: () {}),
        locale: 'ar');
    await _shoot(tester, 'live-workout-home-ar',
        WorkoutHomeScreen(controller: home, onViewPlan: () {}, onOpenWorkout: () {}, onMenu: () {}),
        locale: 'ar');

    // Step 5: the dashboard home, and step 6: the workout detail it opens.
    await _shoot(
        tester,
        'live-home-dashboard',
        HomeScreen(
            controller: home,
            showTabBar: true,
            onOpenToday: (_) {},
            onMessageCoach: () {}));

    final listData = await tester
        .runAsync(() => CachedApiClient(live.api).get('/api/v1/client/workouts?limit=3'));
    String? assignmentId;
    if (listData is Map && listData['items'] is List && (listData['items'] as List).isNotEmpty) {
      assignmentId = '${(listData['items'] as List).first['id']}';
    }
    if (assignmentId != null && assignmentId.isNotEmpty) {
      final detail = WorkoutDetailController(ApiWorkoutDetailSource(live.api), assignmentId);
      await tester.runAsync(detail.load);
      await _shoot(tester, 'live-workout-detail',
          WorkoutDetailScreen(assignmentId: assignmentId, controller: detail, onViewPlan: () {}, onMenu: () {}));
    }

    // Step 7: VIEW PLAN opens the coach's programme with its days and each
    // day's exercises.
    final programme = ProgrammeController(ApiProgrammeSource(live.api));
    await tester.runAsync(programme.load);
    // Step 6b: the session itself, with the assignment's real exercises. The
    // writes are wired to the API, so the screen renders live, not as a demo.
    const sessionAssignment = '2e0a498a-30d7-455f-90b7-0d2d35e5bd8d';
    WorkoutDetail? sessionDetail;
    await tester.runAsync(() async {
      sessionDetail = await ApiWorkoutDetailSource(live.api).load(sessionAssignment);
      await ApiSessionSource(live.api).start(sessionAssignment);
    });
    final loadedSession = sessionDetail;
    if (loadedSession != null) {
      await _shoot(
          tester,
          'live-session',
          SessionLogScreen(
            workoutTitle: loadedSession.title,
            assignmentId: sessionAssignment,
            exercises: [
              for (final exercise in loadedSession.exercises)
                LoggedExercise(
                  name: exercise.name,
                  workoutExerciseId: exercise.id,
                  sets: exercise.sets,
                  reps: exercise.reps,
                  restSeconds: exercise.restSeconds,
                ),
            ],
            logSet: LogSet(_ToolSessionRepository(ApiSessionSource(live.api))),
            onFinish: () {},
          ),
          settle: false);
    }

    await _shoot(tester, 'live-programme', ProgrammeScreen(controller: programme, onBack: () {}));
    await _shoot(tester, 'live-programme-ar', ProgrammeScreen(controller: programme, onBack: () {}),
        locale: 'ar');

    await _shoot(tester, 'live-checkout',
        MembershipConfirmationScreen(plan: live.plans.first, coachName: live.coach.displayName));

    // The live HTTP client keeps a keep-alive timer alive after the last call.
    // Advance fake time past it so the harness does not report a pending timer
    // after the tree is disposed.
    await tester.pump(const Duration(seconds: 5));

    // The framework checks painting debug variables when the body ends, so it
    // is reset here rather than in a tearDown.
    debugNetworkImageHttpClientProvider = null;
  });
}

class _Live {
  _Live({required this.api, required this.coaches, required this.coach, required this.plans});
  final ApiClient api;
  final List<Coach> coaches;
  final Coach coach;
  final List<MembershipPlan> plans;
}


/// The coaches list inside the five-tab shell, which is how it is shown as the
/// first screen after signing in.
class _CoachesInShell extends StatelessWidget {
  const _CoachesInShell(this.controller);

  final CoachesController controller;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return RootShell(
      tabs: clientTabs(
        l: l,
        firstTabLabel: l.allCoaches,
        firstTabIcon: Icons.people_outline_rounded,
        home: CoachesScreen(controller: controller),
        plan: const SizedBox.shrink(),
        progress: const SizedBox.shrink(),
        chat: const SizedBox.shrink(),
        profile: const SizedBox.shrink(),
      ),
    );
  }
}


/// Makes every network image paint in a widget test. The test binding blocks
/// real HTTP, so without this a card's photo is an empty box; with it, every
/// image URL answers with a bundled photo and the cards paint like a device.
class _FakeImageHttpClient implements HttpClient {
  _FakeImageHttpClient(this.bytes);

  final List<int> bytes;

  @override
  Future<HttpClientRequest> getUrl(Uri url) async => _FakeImageRequest(bytes);

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeImageRequest implements HttpClientRequest {
  _FakeImageRequest(this.bytes);

  final List<int> bytes;

  @override
  Future<HttpClientResponse> close() async => _FakeImageResponse(bytes);

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeImageResponse extends Stream<List<int>> implements HttpClientResponse {
  _FakeImageResponse(this.bytes);

  final List<int> bytes;

  @override
  int get statusCode => 200;

  @override
  int get contentLength => bytes.length;

  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) =>
      Stream<List<int>>.fromIterable([bytes])
          .listen(onData, onError: onError, onDone: onDone, cancelOnError: cancelOnError);

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}


/// The session writes for the capture, over the live API.
class _ToolSessionRepository implements SessionRepository {
  const _ToolSessionRepository(this._source);

  final ApiSessionSource _source;

  @override
  Future<Result<List<AssignedSession>>> myAssignments({int limit = 30}) async =>
      const Success<List<AssignedSession>>([]);

  @override
  Future<Result<void>> logSet({
    required String assignmentId,
    required String workoutExerciseId,
    required int setNumber,
    int? reps,
    double? weightKg,
    bool skipped = false,
  }) =>
      Result.guard(() => _source.logSet(
            assignmentId: assignmentId,
            exerciseId: workoutExerciseId,
            setNumber: setNumber,
            reps: reps,
            weightKg: weightKg,
          ));

  @override
  Future<Result<void>> setExerciseStatus({
    required String assignmentId,
    required String workoutExerciseId,
    required String status,
  }) async =>
      const Success<void>(null);
}
