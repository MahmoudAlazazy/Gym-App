// The plan screen as it now ships: no start bar, no row circles. Real rows from
// the API, captured at the same size as the previews he saw.
//
//   cd backend && node dist/index.js &
//   flutter test --no-pub tool/plan_capture_test.dart --update-goldens
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/network/api_client.dart';
import 'package:gym_app/core/network/token_store.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/features/workouts/data/datasources/api_workout_detail_source.dart';
import '../lib/features/workouts/domain/entities/workout_detail.dart';
import 'package:gym_app/features/workouts/presentation/screens/workout_detail_screen.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import 'workout_detail_harness.dart';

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

  testWidgets('the plan screen without the start bar and without row circles',
      (tester) async {
    final assignmentId =
        File('/tmp/plan_assignment.txt').readAsStringSync().trim();
    final tokens = InMemoryTokenStore();
    final api = ApiClient(tokenStore: tokens, baseUrl: 'http://localhost:8099');
    final source = ApiWorkoutDetailSource(api);

    late WorkoutDetail detail;
    await tester.runAsync(() async {
      await tokens.save(
          accessToken: File('/tmp/demo_tok.txt').readAsStringSync().trim(),
          refreshToken: 'unused');
      detail = await source.load(assignmentId);
    });
    expect(detail.exercises.length, 4);

    tester.view.physicalSize = const Size(672, 1900);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    final controller = workoutDetailFor(source, assignmentId);
    await tester.runAsync(() async => controller.load());
    await tester.runAsync(() async {
      await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: WorkoutDetailScreen(
            assignmentId: assignmentId, controller: controller),
      ));
      await tester.pumpAndSettle();
      final context = tester.element(find.byType(MaterialApp));
      for (final exercise in detail.exercises) {
        final url = exercise.mediaUrl;
        if (url == null) continue;
        try {
          await precacheImage(NetworkImage(url), context);
        } catch (_) {}
      }
      await tester.pumpAndSettle();
    });
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/shipped-plan-day.png'),
    );
  });
}
