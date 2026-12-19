// YOUR PLAN on a known day: Wednesday 16 December 2026, with Monday's session
// done, today's on the card and Friday's still ahead.
//
//   flutter test --no-pub tool/plan_today_capture_test.dart --update-goldens
import 'package:gym_app/features/workouts/presentation/workout_detail_cubit.dart';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/ui/theme/app_colors.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/features/plan/domain/entities/week_plan.dart';
import 'package:gym_app/features/plan/domain/repositories/week_plan_repository.dart';
import 'package:gym_app/features/plan/domain/usecases/load_week_plan.dart';
import 'package:gym_app/features/plan/presentation/screens/your_plan_screen.dart';
import 'package:gym_app/features/plan/presentation/week_plan_cubit.dart';
import 'package:gym_app/core/network/api_client.dart';
import 'package:gym_app/core/network/token_store.dart';
import 'package:gym_app/features/workouts/data/datasources/api_workout_detail_source.dart';
import 'package:gym_app/features/workouts/presentation/screens/workout_detail_screen.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import 'stills_overrides.dart';

class _Week implements WeekPlanRepository {
  @override
  Future<WeekPlan?> current({required DateTime today}) async => WeekPlan(
        weekIndex: 1,
        weeks: 4,
        coachName: 'Ahmed Shawky',
        sessions: [
          PlanSession(
              date: DateTime(2026, 12, 14),
              dayOfWeek: 1,
              title: 'Upper Body — Strength',
              workoutId: 'w1',
              assignmentId: 'a1',
              durationMinutes: 45,
              exerciseCount: 6,
              done: true),
          PlanSession(
              date: DateTime(2026, 12, 16),
              dayOfWeek: 3,
              title: 'Shoulders & Arms',
              workoutId: 'w2',
              assignmentId: 'a2',
              durationMinutes: 50,
              exerciseCount: 7,
              muscles: const ['shoulders', 'biceps']),
          PlanSession(
              date: DateTime(2026, 12, 18),
              dayOfWeek: 5,
              title: 'Pull — Back & Biceps',
              workoutId: 'w3',
              assignmentId: 'a3',
              durationMinutes: 45,
              exerciseCount: 5),
          PlanSession(
              date: DateTime(2026, 12, 19), dayOfWeek: 6, label: 'Rest'),
        ],
      );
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
  ]);
  final iconFile = File(
      '/tmp/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (iconFile.existsSync()) {
    final bytes = await iconFile.readAsBytes();
    await (FontLoader('MaterialIcons')
          ..addFont(Future.value(ByteData.view(bytes.buffer))))
        .load();
  }
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = null;
    await _loadFonts();
  });

  testWidgets('a plan card opens its session', (tester) async {
    tester.view.physicalSize = const Size(824, 1784);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    final today = DateTime(2026, 12, 16, 14, 30);
    final controller =
        WeekPlanCubit(LoadWeekPlan(_Week()), clock: () => today);
    await controller.load();
    final nav = GlobalKey<NavigatorState>();
    await tester.pumpWidget(MaterialApp(
      key: const ValueKey('open'),
      navigatorKey: nav,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: YourPlanScreen(
        controller: controller,
        clock: () => today,
        // What the route does: the card hands back the session it carries.
        onOpenSession: (session) => nav.currentState!.push(
          MaterialPageRoute<void>(
            builder: (_) => Scaffold(
              backgroundColor: AppColors.background,
              body: Center(
                child: Text(
                  'SESSION ${session.assignmentId}',
                  style: const TextStyle(color: Colors.white, fontSize: 18),
                ),
              ),
            ),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    // The red card: the next session.
    await tester.tap(find.textContaining('Shoulders').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('SESSION '), findsOneWidget);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/pv-plan-card-opens-ar.png'));
  });

  testWidgets('the session a plan card opens, from the live server',
      (tester) async {
    tester.view.physicalSize = const Size(824, 1784);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    final tokens = InMemoryTokenStore();
    final api = ApiClient(
        tokenStore: tokens, baseUrl: 'https://fitclub-api-9nnt.onrender.com');
    await tester.runAsync(() async {
      await tokens.save(
          accessToken: File('/tmp/user_tok.txt').readAsStringSync().trim(),
          refreshToken: 'unused');
    });
    // The first session of the live programme, the one a card hands over.
    final data = await tester.runAsync(
        () => api.get('/api/v1/client/program')) as Map<String, dynamic>;
    final days = (data['days'] as List<dynamic>);
    final id = '${(days.first as Map<String, dynamic>)['assignment_id']}';
    final controller =
        WorkoutDetailCubit(ApiWorkoutDetailSource(api), id);
    await tester.runAsync(controller.load);
    // The stills are webp on the API and this renderer does not decode webp, so
    // the capture serves the same pictures from png copies on disk.
    final stills =
        jsonDecode(File('/tmp/stills2/map.json').readAsStringSync())
            as Map<String, dynamic>;
    HttpOverrides.global = StillsOverrides(StillsClient({
      for (final e in stills.entries)
        e.key: '/tmp/stills2/${e.value as String}'
    }));
    addTearDown(() => HttpOverrides.global = null);
    await tester.pumpWidget(MaterialApp(
      key: const ValueKey('detail'),
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: WorkoutDetailScreen(
          assignmentId: id, controller: controller, onOpenExercise: (_) {}),
    ));
    await tester.pumpAndSettle();
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 800)));
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/pv-plan-session-open-ar.png'));
  });

  testWidgets('your plan on Wednesday the 16th', (tester) async {
    tester.view.physicalSize = const Size(824, 1784);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    final today = DateTime(2026, 12, 16, 14, 30);

    for (final code in const ['ar', 'en']) {
      final controller =
          WeekPlanCubit(LoadWeekPlan(_Week()), clock: () => today);
      await controller.load();
      await tester.pumpWidget(MaterialApp(
        key: ValueKey(code),
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        locale: Locale(code),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: YourPlanScreen(controller: controller, clock: () => today),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('goldens/pv-plan-today-$code.png'));
    }
  });
}
