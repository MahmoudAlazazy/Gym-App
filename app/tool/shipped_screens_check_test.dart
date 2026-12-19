// Not part of the suite: this drives the two shipped screens against a running
// API on localhost:8099 with the demo client's token, so the captures are the
// real screens with the real rows, and the ticks it taps are checked in the API
// afterwards rather than trusted.
//
//   cd backend && node dist/index.js &
//   flutter test tool/shipped_screens_check_test.dart --update-goldens
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/network/api_client.dart';
import 'package:gym_app/core/network/token_store.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/features/workouts/data/datasources/api_session_source.dart';
import 'package:gym_app/features/workouts/data/datasources/api_workout_detail_source.dart';
import '../lib/features/workouts/domain/entities/workout_detail.dart';
import 'package:gym_app/features/workouts/presentation/screens/exercise_detail_screen.dart';
import 'package:gym_app/features/workouts/presentation/screens/workout_detail_screen.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import 'workout_detail_harness.dart';

const _base = 'http://localhost:8099';
const _assignment = String.fromEnvironment('ASSIGNMENT_ID', defaultValue: '');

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

Widget _app(Widget home, Locale locale) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      locale: locale,
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: home,
    );

Future<void> _precache(WidgetTester tester, List<String?> urls) async {
  final context = tester.element(find.byType(MaterialApp));
  for (final url in urls) {
    if (url == null || url.isEmpty) continue;
    try {
      await precacheImage(NetworkImage(url), context);
    } catch (_) {}
  }
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = null;
    await _loadFonts();
  });

  testWidgets('the plan day and the exercise page, with their writes',
      (tester) async {
    final assignmentId = _assignment.isEmpty
        ? File('/tmp/plan_assignment.txt').readAsStringSync().trim()
        : _assignment;
    final token = File('/tmp/demo_tok.txt').readAsStringSync().trim();
    final tokens = InMemoryTokenStore();
    final api = ApiClient(tokenStore: tokens, baseUrl: _base);
    final detailSource = ApiWorkoutDetailSource(api);
    final session = ApiSessionSource(api);

    late WorkoutDetail detail;
    await tester.runAsync(() async {
      await tokens.save(accessToken: token, refreshToken: 'unused');
      detail = await detailSource.load(assignmentId);
    });
    expect(detail.exercises.length, 4);
    expect(detail.coachName, isNotNull);
    expect(detail.exercises.first.mediaUrl, isNotNull);
    expect(detail.exercises.first.bodyPart, isNotNull);

    tester.view.physicalSize = const Size(672, 1900);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    for (final locale in const [Locale('en'), Locale('ar')]) {
      final controller = workoutDetailFor(detailSource, assignmentId);
      await tester.runAsync(() async => controller.load());
      final page = _app(
        WorkoutDetailScreen(assignmentId: assignmentId, controller: controller),
        locale,
      );
      await tester.runAsync(() async {
        await tester.pumpWidget(page);
        await tester.pumpAndSettle();
        await _precache(tester, [for (final e in detail.exercises) e.mediaUrl]);
        await tester.pumpAndSettle();
      });
      await tester.pumpAndSettle();
      final suffix = locale.languageCode == 'ar' ? '-ar' : '';
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/shipped-plan-day$suffix.png'),
      );
    }

    // The exercise page, opened the way the play button opens it.
    final row = detail.exercises.first;
    for (final locale in const [Locale('en'), Locale('ar')]) {
      final page = _app(
        ExerciseDetailScreen(
          name: row.name,
          mediaUrl: row.mediaUrl,
          mediaClipUrl: row.mediaClipUrl,
          bodyPart: row.bodyPart,
          equipment: row.equipment,
          instructions:
              locale.languageCode == 'ar' && row.instructionsAr.isNotEmpty
                  ? row.instructionsAr
                  : row.instructions,
          targetMuscle: row.targetMuscle,
          secondaryMuscles:
              locale.languageCode == 'ar' && row.secondaryMusclesAr.isNotEmpty
                  ? row.secondaryMusclesAr
                  : row.secondaryMuscles,
          assignmentId: assignmentId,
          workoutExerciseId: row.id,
          sets: row.sets,
          reps: row.reps,
          targetWeightKg: row.targetWeightKg,
          restSeconds: row.restSeconds,
          sessionSource: session,
        ),
        locale,
      );
      await tester.runAsync(() async {
        await tester.pumpWidget(page);
        await tester.pumpAndSettle();
        await _precache(tester, [row.mediaUrl]);
        await tester.pumpAndSettle();
      });
      await tester.pumpAndSettle();
      final suffix = locale.languageCode == 'ar' ? '-ar' : '';
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/shipped-exercise-page$suffix.png'),
      );
    }

    // Ticking a set writes a workout_logs row: tap it and read the logs back.
    await tester.runAsync(() async {
      await tester.pumpWidget(_app(
        ExerciseDetailScreen(
          name: row.name,
          mediaUrl: row.mediaUrl,
          mediaClipUrl: row.mediaClipUrl,
          instructions: row.instructions,
          targetMuscle: row.targetMuscle,
          secondaryMuscles: row.secondaryMuscles,
          assignmentId: assignmentId,
          workoutExerciseId: row.id,
          sets: row.sets,
          reps: row.reps,
          targetWeightKg: row.targetWeightKg,
          restSeconds: row.restSeconds,
          sessionSource: session,
        ),
        const Locale('en'),
      ));
      await tester.pumpAndSettle();
      await _precache(tester, [row.mediaUrl]);
      await tester.pumpAndSettle();
    });
    final logsBefore = await api.get('/api/v1/client/workouts/$assignmentId');
    final before = ((logsBefore as Map)['logs'] as List?)?.length ?? 0;
    await tester.tap(find.byIcon(Icons.check_rounded).first);
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 900)));
    await tester.pump();
    final logsAfter = await api.get('/api/v1/client/workouts/$assignmentId');
    final afterCount = ((logsAfter as Map)['logs'] as List?)?.length ?? 0;
    debugPrint('set tick: logs $before -> $afterCount');
    expect(afterCount, greaterThan(before),
        reason: 'the tick has to write a set log');
    // Let the rest timer run out so no timer is left pending.
    await tester.pump(const Duration(seconds: 120));
  });
}
