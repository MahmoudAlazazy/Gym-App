// The exercise page as it now ships, opened from a plan row: the video, the
// coach's sets card, the muscles, how to do it, and the rest bar with Finish
// pinned at the bottom.
//
//   cd backend && node dist/index.js &
//   flutter test --no-pub tool/exercise_page_capture_test.dart --update-goldens
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/network/api_client.dart';
import 'package:gym_app/core/network/token_store.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/features/workouts/data/datasources/api_workout_detail_source.dart';
import '../lib/features/workouts/domain/entities/workout_detail.dart';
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

  testWidgets('the exercise page from a plan row', (tester) async {
    final tokens = InMemoryTokenStore();
    final api = ApiClient(tokenStore: tokens, baseUrl: 'http://localhost:8099');
    final assignmentId =
        File('/tmp/plan_assignment.txt').readAsStringSync().trim();
    late WorkoutDetail detail;
    await tester.runAsync(() async {
      await tokens.save(
          accessToken: File('/tmp/demo_tok.txt').readAsStringSync().trim(),
          refreshToken: 'unused');
      detail = await ApiWorkoutDetailSource(api).load(assignmentId);
    });
    final row = detail.exercises.first;
    expect(row.mediaUrl, isNotNull);

    tester.view.physicalSize = const Size(672, 1900);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    for (final locale in const [Locale('en'), Locale('ar')]) {
      final arabic = locale.languageCode == 'ar';
      final page = MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        locale: locale,
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: ExerciseDetailScreen(
          name: row.name,
          mediaUrl: row.mediaUrl,
          mediaClipUrl: row.mediaClipUrl,
          bodyPart: arabic ? (row.bodyPartAr ?? row.bodyPart) : row.bodyPart,
          equipment:
              arabic ? (row.equipmentAr ?? row.equipment) : row.equipment,
          instructions: arabic && row.instructionsAr.isNotEmpty
              ? row.instructionsAr
              : row.instructions,
          targetMuscle: row.targetMuscle,
          secondaryMuscles: arabic && row.secondaryMusclesAr.isNotEmpty
              ? row.secondaryMusclesAr
              : row.secondaryMuscles,
          assignmentId: assignmentId,
          workoutExerciseId: row.id,
          sets: row.sets,
          reps: row.reps,
          targetWeightKg: row.targetWeightKg,
          restSeconds: row.restSeconds,
        ),
      );
      await tester.runAsync(() async {
        await tester.pumpWidget(page);
        await tester.pumpAndSettle();
        try {
          await precacheImage(NetworkImage(row.mediaUrl!),
              tester.element(find.byType(MaterialApp)));
        } catch (_) {}
        await tester.pumpAndSettle();
      });
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile(
            'goldens/shipped-exercise-page${arabic ? '-ar' : ''}.png'),
      );
    }
  });
}
