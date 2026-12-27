// One real capture of the exercise detail page, reading the live catalogue:
// the Arabic name, tags and instructions from the imported row, and its own
// still fetched over the network from our API.
//
// A headless render has no video platform, so the clip cannot play here: the
// media area shows the still, which is a frame of the same animation. The clip
// itself is served by the API and plays on a device.
//
//   flutter test tool/catalogue_preview_test.dart --update-goldens \
//     --dart-define=API_BASE_URL=http://localhost:8099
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
import 'package:gym_app/features/workouts/presentation/screens/exercise_detail_screen.dart';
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
  final iconFile = File(
      '/tmp/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (iconFile.existsSync()) {
    final bytes = await iconFile.readAsBytes();
    final loader = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.view(bytes.buffer)));
    await loader.load();
  }
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = null;
    await _loadFonts();
  });

  testWidgets('the exercise detail page from the live catalogue',
      (tester) async {
    final tokens = InMemoryTokenStore();
    final api = ApiClient(tokenStore: tokens, baseUrl: 'http://localhost:8099');
    late CatalogueExercise exercise;
    await tester.runAsync(() async {
      await tokens.save(
          accessToken:
              File('/tmp/progress_token.txt').readAsStringSync().trim(),
          refreshToken: 'unused');
      final source = ApiCatalogueDataSource(CachedApiClient(api));
      final rows = await source.browse(query: 'bench press', limit: 5);
      exercise = rows.firstWhere(
          (r) => r.mediaClipUrl != null && r.instructionsAr.isNotEmpty,
          orElse: () => rows.first);
    });
    expect(exercise.mediaUrl, isNotNull);
    expect(exercise.instructionsAr, isNotEmpty);

    tester.view.physicalSize = const Size(672, 1456);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    final page = MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: ExerciseDetailScreen(
        name: exercise.displayName(arabic: true),
        mediaUrl: exercise.mediaUrl,
        mediaClipUrl: exercise.mediaClipUrl,
        bodyPart: exercise.bodyPartFor(arabic: true),
        equipment: exercise.equipmentFor(arabic: true),
        instructions: exercise.instructionsFor(arabic: true),
        targetMuscle: exercise.targetMuscle,
        secondaryMuscles: exercise.secondaryMuscles,
      ),
    );

    // The still is a network image: it only decodes if the frame is built and
    // settled inside runAsync, where real IO is allowed to finish.
    await tester.runAsync(() async {
      await tester.pumpWidget(page);
      await tester.pumpAndSettle();
      final context = tester.element(find.byType(MaterialApp));
      await precacheImage(NetworkImage(exercise.mediaUrl!), context);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
    });
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/pv-exercise-detail-ar.png'),
    );
    debugPrint('captured ${exercise.name} / ${exercise.nameAr}');
    await tester.pump(const Duration(seconds: 25));
  });
}
