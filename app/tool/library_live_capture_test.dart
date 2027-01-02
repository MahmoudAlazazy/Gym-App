// The exercise library against the live catalogue.
//
// A golden has no clock for a socket, so the answers are fetched for real first
// (the first page, a muscle chip's page, a search page) and the screen is handed
// a repository that returns exactly those answers while recording what it was
// asked. The captures are of real catalogue rows, and the test asserts the
// screen asked the server for the chip and for the search.
//
//   flutter test --no-pub tool/library_live_capture_test.dart --update-goldens
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/network/api_cache.dart';
import 'package:gym_app/core/network/api_client.dart';
import 'package:gym_app/core/network/token_store.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/features/catalogue/data/datasources/api_catalogue_data_source.dart';
import 'package:gym_app/features/catalogue/domain/entities/catalogue_exercise.dart';
import 'package:gym_app/features/catalogue/domain/entities/catalogue_filters.dart';
import 'package:gym_app/features/catalogue/domain/repositories/catalogue_repository.dart';
import 'package:gym_app/features/catalogue/domain/usecases/browse_catalogue.dart';
import 'package:gym_app/features/catalogue/presentation/screens/all_exercises_screen.dart';
import 'package:gym_app/features/catalogue/presentation/widgets/exercise_row.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import 'stills_overrides.dart';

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
  final iconFile = File(
      '/tmp/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (iconFile.existsSync()) {
    final bytes = await iconFile.readAsBytes();
    final loader = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.view(bytes.buffer)));
    await loader.load();
  }
}

/// Answers with rows the live API already returned for the same question, and
/// keeps the questions so the test can check what the screen asked for.
class _Answered implements CatalogueRepository {
  _Answered(this.answers);

  final Map<String, List<CatalogueExercise>> answers;
  final List<String> asked = [];

  static String _key(String query, String? bodyPart) =>
      '${query.trim().toLowerCase()}|${bodyPart ?? ''}';

  @override
  Future<List<CatalogueExercise>> browse({
    String query = '',
    String? bodyPart,
    String? equipment,
    String? target,
    int limit = 50,
    int page = 1,
  }) async {
    final key = _key(query, bodyPart);
    asked.add(key);
    return answers[key] ?? const [];
  }

  @override
  Future<CatalogueExercise?> byId(String id) async => null;
  @override
  Future<int> count(
      {String query = '',
      String? bodyPart,
      String? equipment,
      String? target}) async =>
      (await browse(query: query, bodyPart: bodyPart, equipment: equipment))
          .length;


  /// The values the sheets offer, off the rows this harness replays - what the
  /// real repository reads from /catalogue/meta.
  @override
  Future<CatalogueFilters> filters() async {
    final rows = answers.values.expand((rows) => rows);
    return CatalogueFilters(
      bodyParts: {for (final r in rows) r.bodyPart}.toList()..sort(),
      equipment: {for (final r in rows) r.equipment}.toList()..sort(),
      targetMuscles: {
        for (final r in rows)
          if ((r.targetMuscle ?? '').isNotEmpty) r.targetMuscle!,
      }.toList()
        ..sort(),
    );
  }
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = null;
    await _loadFonts();
  });

  testWidgets('the library reads the catalogue from the live API',
      (tester) async {
    final tokens = InMemoryTokenStore();
    final api = ApiClient(
        tokenStore: tokens, baseUrl: 'https://fitclub-api-9nnt.onrender.com');
    final stills = jsonDecode(File('/tmp/stills/index.json').readAsStringSync())
        as Map<String, dynamic>;
    late List<CatalogueExercise> first, back, press;
    await tester.runAsync(() async {
      await tokens.save(
          accessToken: File('/tmp/prod_tok.txt').readAsStringSync().trim(),
          refreshToken: 'unused');
      final source = ApiCatalogueDataSource(CachedApiClient(api));
      // Only rows whose still is in the png cache: the API serves webp, which
      // this renderer cannot decode, and a capture full of empty frames would
      // not be what the phone shows.
      List<CatalogueExercise> withStills(List<CatalogueExercise> rows) => [
            for (final e in rows)
              if (stills
                  .containsKey(Uri.parse(e.mediaUrl ?? '').pathSegments.last))
                e,
          ];
      first = withStills(await source.browse(limit: 100)).take(40).toList();
      back = withStills(await source.browse(bodyPart: 'back', limit: 100));
      press = withStills(await source.browse(query: 'press', limit: 100));
    });
    expect(first, isNotEmpty,
        reason: 'the catalogue has to answer before it can be drawn');
    expect(back, isNotEmpty);
    expect(press, isNotEmpty);
    expect(first.length, greaterThan(8));

    // The rows' thumbnails are webp on the API: serve the png copies so the
    // capture shows the picture the phone draws.
    HttpOverrides.global = StillsOverrides(StillsClient(
        {for (final e in stills.entries) e.key: e.value as String}));
    addTearDown(() => HttpOverrides.global = null);

    final repo = _Answered({
      '|': first,
      '|back': back,
      'press|': press,
    });
    final browse = BrowseCatalogue(repo);

    tester.view.physicalSize = const Size(672, 1500);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    for (final locale in const ['ar', 'en']) {
      await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        locale: Locale(locale),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: AllExercisesScreen(browse: browse, onOpen: (_) {}),
      ));
      await tester.pumpAndSettle();
      // The row thumbnails are remote stills: let them decode, or the capture
      // shows the frames before the pictures arrive.
      await tester.runAsync(() async {
        final anchor = tester.element(find.byType(AllExercisesScreen));
        for (final e in first.take(5)) {
          final url = e.mediaUrl;
          if (url == null || url.isEmpty) continue;
          try {
            await precacheImage(NetworkImage(url), anchor)
                .timeout(const Duration(seconds: 3));
          } catch (_) {
            // A still that does not load is the app's own fallback's problem.
          }
        }
      });
      await tester.pumpAndSettle();
      expect(find.byType(ExerciseRow), findsWidgets,
          reason: 'real catalogue rows are on the page');
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('goldens/pv-library-live-$locale.png'));

      // A muscle chip is a server question, not a local filter.
      final l =
          AppLocalizations.of(tester.element(find.byType(AllExercisesScreen)));
      final chip = AllExercisesScreen.filters[1].label(l);
      await tester.tap(find.text(chip).first);
      await tester.pumpAndSettle();
      expect(repo.asked.last, '|back',
          reason: 'the back chip has to ask the server for the back');
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('goldens/pv-library-chip-$locale.png'));

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    }

    // A search is a server question too.
    final search = _Answered({'|': first, 'press|': press});
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: AllExercisesScreen(browse: BrowseCatalogue(search), onOpen: (_) {}),
    ));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'press');
    await tester.pumpAndSettle();
    expect(search.asked, contains('press|'));
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/pv-library-search-ar.png'));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    // Let the pooled connections close before the test ends.
    await tester.pump(const Duration(seconds: 21));
  });
}
