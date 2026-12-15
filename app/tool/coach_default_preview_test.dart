// Renders the surfaces that show the default coach picture, with the bytes the
// server actually returns for it. Not a golden baseline: a capture tool, run on
// demand.
//
//   flutter test tool/coach_default_preview_test.dart --update-goldens
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/constants/coach_defaults.dart';
import 'package:gym_app/core/network/api_client.dart';
import 'package:gym_app/core/network/token_store.dart';
import 'package:gym_app/core/ui/navigation/root_shell.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/features/auth/data/datasources/auth_api_data_source.dart';
import 'package:gym_app/features/coaches/data/datasources/api_coach_data_source.dart';
import 'package:gym_app/features/coaches/data/repositories/coach_directory_repository_impl.dart';
import 'package:gym_app/features/coaches/domain/entities/coach.dart';
import 'package:gym_app/features/coaches/domain/usecases/load_coaches.dart';
import 'package:gym_app/features/coaches/presentation/coaches_controller.dart';
import 'package:gym_app/features/coaches/presentation/screens/coach_profile_screen.dart';
import 'package:gym_app/features/coaches/presentation/screens/coaches_screen.dart';
import 'package:gym_app/features/home/domain/entities/home_overview.dart';
import 'package:gym_app/features/home/domain/repositories/home_repository.dart';
import 'package:gym_app/features/home/domain/usecases/load_home_overview.dart';
import 'package:gym_app/features/home/presentation/home_controller.dart';
import 'package:gym_app/features/home/presentation/screens/home_screen.dart';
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
  final iconFile =
      File('/tmp/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (iconFile.existsSync()) {
    final bytes = await iconFile.readAsBytes();
    final loader = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.view(bytes.buffer)));
    await loader.load();
  }
}

/// The bytes the live server returns for the default coach picture.
Future<List<int>> _fetchDefaultPhoto() async {
  final client = HttpClient();
  try {
    final request = await client.getUrl(Uri.parse(CoachDefaults.photoUrl));
    final response = await request.close();
    final bytes = <int>[];
    await for (final chunk in response) {
      bytes.addAll(chunk);
    }
    if (response.statusCode != 200 || bytes.isEmpty) {
      throw StateError('the default picture did not come back: ${response.statusCode}');
    }
    return bytes;
  } finally {
    client.close(force: true);
  }
}

Future<void> _shoot(WidgetTester tester, String name, Widget screen,
    {String locale = 'en', bool settle = true}) async {
  tester.view.physicalSize = const Size(672, 1456);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.dark,
    locale: Locale(locale),
    supportedLocales: const [Locale('en'), Locale('ar')],
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: KeyedSubtree(key: ValueKey('$name-$locale'), child: screen),
  ));
  // Every network image answers with the server's own bytes for the default
  // artwork, so the frame shows what a device draws. The list card paints the
  // picture as a decoration rather than an image widget, so the default is
  // decoded by hand here; the cache then serves it to the card.
  await tester.runAsync(() async {
    final anchor = tester.element(find.byType(MaterialApp));
    await precacheImage(NetworkImage(CoachDefaults.photoUrl), anchor,
        onError: (Object _, StackTrace? __) {});
    for (final element in find.byType(Image).evaluate()) {
      await precacheImage((element.widget as Image).image, element,
          onError: (Object _, StackTrace? __) {});
    }
  });
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump(const Duration(milliseconds: 400));
  }
  await tester.pump(const Duration(milliseconds: 250));
  await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/$name.png'));
}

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

/// A client who is subscribed to a coach with no photo of his own.
class _HomeWithCoach implements HomeRepository {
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
        progress:
            WeeklyProgress(completedDays: 4, targetDays: 5, streakDays: 12, caloriesKcal: 420),
      );
}

/// The default artwork's bytes, fetched once before any test runs: a real
/// HttpClient started inside a test body leaves a connection timer behind.
late List<int> _photoBytes;

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    // This file talks to the live API and the live photo host; the test binding
    // fakes every HttpClient, so the real one goes back for this file only.
    HttpOverrides.global = null;
    await _loadFonts();
    _photoBytes = await _fetchDefaultPhoto();
  });

  testWidgets('the default coach picture on every surface that shows one', (tester) async {
    debugNetworkImageHttpClientProvider = () => _FakeImageHttpClient(_photoBytes);

    // The coaches list, signed in as the demo client. Three of the nine coaches
    // in the directory have no photo of their own.
    final tokens = InMemoryTokenStore();
    final api = ApiClient(tokenStore: tokens, baseUrl: _base);
    late List<Coach> coaches;
    await tester.runAsync(() async {
      await AuthApiDataSource(api, tokens).signIn(email: _clientEmail, password: _password);
      coaches = await CoachDirectoryRepositoryImpl(ApiCoachDataSource(api)).listed(limit: 50);
    });
    final controller =
        CoachesController(LoadCoaches(CoachDirectoryRepositoryImpl(ApiCoachDataSource(api))));
    await tester.runAsync(controller.load);
    await _shoot(tester, 'pv-coach-default-list', _CoachesInShell(controller), settle: false);

    // His page, for a coach with no photo of his own: the hero is the default.
    final bare = coaches.firstWhere((c) => (c.coverUrl ?? '').isEmpty,
        orElse: () => Coach(
            id: coaches.first.id,
            headline: coaches.first.headline ?? '',
            displayName: coaches.first.displayName,
          ));
    await _shoot(
      tester,
      'pv-coach-default-profile',
      CoachProfileScreen(coach: bare, onContinue: (_, __) {}),
    );

    // The home card, for a client whose coach has no photo.
    final home = HomeController(LoadHomeOverview(_HomeWithCoach()));
    await tester.runAsync(home.load);
    await _shoot(tester, 'pv-coach-default-home', HomeScreen(controller: home, showTabBar: false));

    // The same picture on the client's own language, where the card layout is
    // mirrored.
    await _shoot(tester, 'pv-coach-default-list-ar', _CoachesInShell(controller),
        locale: 'ar', settle: false);

    // The list's search field keeps a debounce timer; let it fire so the test
    // ends with nothing pending.
    await tester.pump(const Duration(seconds: 2));

    // Reset inside the body: the framework checks the painting debug variables
    // before it runs teardowns.
    debugNetworkImageHttpClientProvider = null;
  });
}

/// Makes every network image paint in a widget test: the binding blocks real
/// HTTP, so without this the cards would paint their fallback instead.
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
      Stream<List<int>>.value(bytes).listen(onData,
          onError: onError, onDone: onDone, cancelOnError: cancelOnError);

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}
