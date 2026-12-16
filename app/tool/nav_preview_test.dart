// Preview for approval: chat off the bar and onto a floating button, and the
// new "All exercises" tab in its place.
//
//   cd backend && PORT=8099 node dist/index.js &
//   flutter test --no-pub tool/nav_preview_test.dart --update-goldens
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/network/api_cache.dart';
import 'package:gym_app/core/network/api_client.dart';
import 'package:gym_app/core/network/token_store.dart';
import 'package:gym_app/core/ui/navigation/root_shell.dart';
import 'package:gym_app/core/ui/theme/app_colors.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/features/catalogue/data/datasources/api_catalogue_data_source.dart';
import 'package:gym_app/features/catalogue/data/repositories/catalogue_repository_impl.dart';
import 'package:gym_app/features/catalogue/domain/entities/catalogue_exercise.dart';
import 'package:gym_app/features/catalogue/domain/usecases/browse_catalogue.dart';
import 'package:gym_app/features/catalogue/presentation/screens/all_exercises_screen.dart';
import 'package:gym_app/features/home/domain/entities/home_overview.dart';
import 'package:gym_app/features/home/domain/repositories/home_repository.dart';
import 'package:gym_app/features/home/domain/usecases/load_home_overview.dart';
import 'package:gym_app/features/home/presentation/home_controller.dart';
import 'package:gym_app/features/home/presentation/screens/home_screen.dart';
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
    final loader = FontLoader('MaterialIcons')..addFont(Future.value(ByteData.view(bytes.buffer)));
    await loader.load();
  }
}

class _Home implements HomeRepository {
  @override
  Future<HomeOverview> load({required DateTime today}) async => const HomeOverview(
        firstName: 'Mahmoud',
        coach: CoachSummary(id: 'coach-1', name: 'Ahmed Shawky', headline: 'Strength & Muscle'),
        today: TodayWorkout(
          assignmentId: 'a1',
          workoutId: 'w1',
          title: 'Upper Body — Strength',
          durationMinutes: 60,
          exerciseCount: 6,
        ),
        progress:
            WeeklyProgress(completedDays: 3, targetDays: 4, streakDays: 12, caloriesKcal: 420),
      );
}

/// The chat, off the bar: one round red button over the bar, bottom right.
class ChatBubble extends StatelessWidget {
  const ChatBubble({super.key, this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          color: AppColors.red,
          shape: BoxShape.circle,
          boxShadow: const [
            BoxShadow(color: Color(0x66000000), blurRadius: 14, offset: Offset(0, 6)),
          ],
        ),
        child: const Icon(Icons.chat_bubble_rounded, color: Colors.white, size: 25),
      ),
    );
  }
}

/// Serves the catalogue's stills from png copies on disk: they are webp on the
/// API, and this renderer does not decode webp. The bytes are the same pictures
/// the phone draws, so the capture shows what he will see.
class _StillsClient implements HttpClient {
  _StillsClient(this.files);
  final Map<String, String> files;

  @override
  Future<HttpClientRequest> getUrl(Uri url) async {
    // Keyed on the upload id, the last path segment: the app builds the still's
    // URL from its own base, which is the live host, not the one under test.
    final path = files[url.pathSegments.isEmpty ? '' : url.pathSegments.last];
    if (path == null) return _Missing();
    return _StillRequest(File(path).readAsBytesSync());
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _StillsOverrides extends HttpOverrides {
  _StillsOverrides(this.client);
  final HttpClient client;

  @override
  HttpClient createHttpClient(SecurityContext? context) => client;
}

class _Missing implements HttpClientRequest {
  @override
  Future<HttpClientResponse> close() async => _StillResponse(const []);
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _StillRequest implements HttpClientRequest {
  _StillRequest(this.bytes);
  final List<int> bytes;
  @override
  Future<HttpClientResponse> close() async => _StillResponse(bytes);
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _StillResponse extends Stream<List<int>> implements HttpClientResponse {
  _StillResponse(this.bytes);
  final List<int> bytes;

  @override
  int get statusCode => bytes.isEmpty ? 404 : 200;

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
      Stream<List<int>>.value(bytes)
          .listen(onData, onError: onError, onDone: onDone, cancelOnError: cancelOnError);

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = null;
    await _loadFonts();
  });

  testWidgets('chat on a floating button and the all-exercises tab', (tester) async {
    final tokens = InMemoryTokenStore();
    final api = ApiClient(tokenStore: tokens, baseUrl: 'http://localhost:8099');
    final browse = BrowseCatalogue(
        CatalogueRepositoryImpl(ApiCatalogueDataSource(CachedApiClient(api))));
    await tester.runAsync(() async {
      await tokens.save(
          accessToken: File('/tmp/real_tok.txt').readAsStringSync().trim(),
          refreshToken: 'unused');
    });
    final home = HomeController(LoadHomeOverview(_Home()));
    await tester.runAsync(home.load);
    // The catalogue, read once up front: a live read inside the pump would be
    // waiting on a network that the test clock does not run.
    late List<CatalogueExercise> exercises;
    await tester.runAsync(() async {
      final lists = await Future.wait([
        for (final code in ['chest', 'back', 'upper legs', 'lower legs', 'shoulders', 'upper arms', 'lower arms', 'waist'])
          browse(bodyPart: code, limit: 12),
      ]);
      exercises = [for (final list in lists) ...list];
    });

    tester.view.physicalSize = const Size(672, 1456);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    Future<void> shoot(String name, Widget screen, String locale) async {
      await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        locale: Locale(locale),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: KeyedSubtree(key: ValueKey('$name-$locale'), child: screen),
      ));
      await tester.pumpAndSettle();
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 400)));
      await tester.pumpAndSettle();
      await expectLater(
          find.byType(MaterialApp), matchesGoldenFile('goldens/$name-$locale.png'));
    }

    Widget shell(AppLocalizations l) => RootShell(
          floatingAction: ChatBubble(onTap: () {}),
          tabs: [
            RootTab(icon: Icons.home_rounded, label: l.navHome, screen: HomeScreen(controller: home, showTabBar: false)),
            RootTab(icon: Icons.assignment_outlined, label: l.navPlans, screen: const SizedBox.shrink()),
            RootTab(icon: Icons.bar_chart_rounded, label: l.navProgress, screen: const SizedBox.shrink()),
            RootTab(
                icon: Icons.fitness_center_rounded,
                label: l.navLibrary,
                screen: AllExercisesScreen(exercises: exercises, onOpen: (_) {})),
            RootTab(icon: Icons.person_outline_rounded, label: l.navProfile, screen: const SizedBox.shrink()),
          ],
        );

    // From here on every image request is answered from the png copies.
    final stills = jsonDecode(File('/tmp/stills/index.json').readAsStringSync())
        as Map<String, dynamic>;
    HttpOverrides.global = _StillsOverrides(
        _StillsClient({for (final e in stills.entries) e.key: e.value as String}));
    addTearDown(() => HttpOverrides.global = null);

    for (final locale in ['ar', 'en']) {
      await shoot('pv-nav-home', Builder(builder: (context) => shell(AppLocalizations.of(context))), locale);
      // The exercises tab, tapped the way he would tap it.
      await tester.tap(find.byIcon(Icons.fitness_center_rounded));
      await tester.pumpAndSettle();
      await tester.pumpAndSettle();
      await expectLater(
          find.byType(MaterialApp), matchesGoldenFile('goldens/pv-nav-exercises-$locale.png'));
    }
  });
}
