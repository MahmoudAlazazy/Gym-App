// The whole flow, twice: the plan the coach sent, and the one the client built
// himself. Real screens, real rows, captured from a local API.
//
//   cd backend && node dist/index.js &
//   flutter test --no-pub tool/flow_capture_test.dart --update-goldens
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/network/api_cache.dart';
import 'package:gym_app/core/network/api_client.dart';
import 'package:gym_app/core/network/token_store.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/features/plan/data/datasources/api_week_plan_data_source.dart';
import 'package:gym_app/features/plan/data/repositories/week_plan_repository_impl.dart';
import 'package:gym_app/features/plan/domain/usecases/load_week_plan.dart';
import 'package:gym_app/features/plan/presentation/screens/your_plan_screen.dart';
import 'package:gym_app/features/plan/presentation/plan_cubit.dart';
import 'package:gym_app/features/workouts/data/datasources/api_workout_detail_source.dart';
import '../lib/features/workouts/domain/entities/workout_detail.dart';
import 'package:gym_app/features/workouts/presentation/screens/exercise_detail_screen.dart';
import 'package:gym_app/features/workouts/presentation/screens/workout_detail_screen.dart';
import 'package:gym_app/features/workouts/presentation/widgets/muscle_map_body.dart';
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

  testWidgets('the coach flow and the client-made flow', (tester) async {
    final tokens = InMemoryTokenStore();
    final api = ApiClient(tokenStore: tokens, baseUrl: 'http://localhost:8099');
    final coachAssignment =
        File('/tmp/plan_assignment.txt').readAsStringSync().trim();
    final ownAssignment =
        File('/tmp/self_assignment.txt').readAsStringSync().trim();
    final detailSource = ApiWorkoutDetailSource(api);

    late WorkoutDetail coachPlan;
    late WorkoutDetail ownPlan;
    await tester.runAsync(() async {
      // The body diagram's path data, before the first frame: the widget paints
      // a loading line until it is there, and a test frame would capture that.
      await MuscleMapBody.preload();
      await tokens.save(
          accessToken: File('/tmp/demo_tok.txt').readAsStringSync().trim(),
          refreshToken: 'unused');
      coachPlan = await detailSource.load(coachAssignment);
      ownPlan = await detailSource.load(ownAssignment);
    });
    expect(coachPlan.exercises, isNotEmpty);
    expect(ownPlan.exercises, isNotEmpty);

    tester.view.physicalSize = const Size(672, 1900);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    Future<void> shoot(String name, Widget home,
        {List<String?> precache = const []}) async {
      await tester.runAsync(() async {
        await tester.pumpWidget(MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.dark,
          locale: const Locale('ar'),
          supportedLocales: const [Locale('en'), Locale('ar')],
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: home,
        ));
        await tester.pumpAndSettle();
        final context = tester.element(find.byType(MaterialApp));
        for (final url in precache) {
          if (url == null || url.isEmpty) continue;
          try {
            await precacheImage(NetworkImage(url), context);
          } catch (_) {}
        }
        await tester.pumpAndSettle();
      });
      await tester.pumpAndSettle();
      await expectLater(
          find.byType(MaterialApp), matchesGoldenFile('goldens/$name.png'));
    }

    // The plans screen, as the app opens it: the week the coach sent.
    final week = PlanCubit(LoadWeekPlan(
        WeekPlanRepositoryImpl(ApiWeekPlanDataSource(CachedApiClient(api)))));
    await tester.runAsync(week.load);
    await shoot('flow-coach-1-plans', YourPlanScreen(controller: week));

    final coachController =
        workoutDetailFor(detailSource, coachAssignment);
    await tester.runAsync(coachController.load);
    await shoot(
      'flow-coach-2-plan',
      WorkoutDetailScreen(
          assignmentId: coachAssignment, controller: coachController),
      precache: [for (final e in coachPlan.exercises) e.mediaUrl],
    );

    final coachRow = coachPlan.exercises.first;
    await shoot(
      'flow-coach-3-exercise',
      ExerciseDetailScreen(
        name: coachRow.nameAr?.trim().isNotEmpty == true
            ? coachRow.nameAr!.trim()
            : coachRow.name,
        mediaUrl: coachRow.mediaUrl,
        mediaClipUrl: coachRow.mediaClipUrl,
        instructions: coachRow.instructionsAr.isNotEmpty
            ? coachRow.instructionsAr
            : coachRow.instructions,
        targetMuscle: coachRow.targetMuscle,
        secondaryMuscles: coachRow.secondaryMuscles,
        assignmentId: coachAssignment,
        workoutExerciseId: coachRow.id,
        sets: coachRow.sets,
        reps: coachRow.reps,
        targetWeightKg: coachRow.targetWeightKg,
        restSeconds: coachRow.restSeconds,
      ),
      precache: [coachRow.mediaUrl],
    );

    // The same two screens for the workout he built himself.
    final ownController = workoutDetailFor(detailSource, ownAssignment);
    await tester.runAsync(ownController.load);
    await shoot(
      'flow-mine-1-plan',
      WorkoutDetailScreen(
          assignmentId: ownAssignment, controller: ownController),
      precache: [for (final e in ownPlan.exercises) e.mediaUrl],
    );

    final ownRow = ownPlan.exercises.first;
    await shoot(
      'flow-mine-2-exercise',
      ExerciseDetailScreen(
        name: ownRow.nameAr?.trim().isNotEmpty == true
            ? ownRow.nameAr!.trim()
            : ownRow.name,
        mediaUrl: ownRow.mediaUrl,
        mediaClipUrl: ownRow.mediaClipUrl,
        instructions: ownRow.instructionsAr.isNotEmpty
            ? ownRow.instructionsAr
            : ownRow.instructions,
        targetMuscle: ownRow.targetMuscle,
        secondaryMuscles: ownRow.secondaryMuscles,
        assignmentId: ownAssignment,
        workoutExerciseId: ownRow.id,
        sets: ownRow.sets,
        reps: ownRow.reps,
        targetWeightKg: ownRow.targetWeightKg,
        restSeconds: ownRow.restSeconds,
      ),
      precache: [ownRow.mediaUrl],
    );
  });
}
