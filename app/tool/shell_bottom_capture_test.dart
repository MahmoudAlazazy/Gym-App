// The bottom of every tab: the page runs to the bar, and the round chat button
import 'dart:convert';
// floats over it instead of owning a strip of its own above the bar.
//
//   flutter test --no-pub tool/shell_bottom_capture_test.dart --update-goldens
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/ui/navigation/nav_support.dart';
import 'package:gym_app/core/ui/navigation/root_shell.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/core/ui/widgets/chat_bubble.dart';
import 'package:gym_app/features/catalogue/domain/entities/catalogue_exercise.dart';
import 'package:gym_app/features/catalogue/presentation/screens/all_exercises_screen.dart';
import 'package:gym_app/features/home/domain/entities/home_overview.dart';
import 'package:gym_app/features/home/domain/repositories/home_repository.dart';
import 'package:gym_app/features/home/domain/usecases/load_home_overview.dart';
import 'package:gym_app/features/home/presentation/home_controller.dart';
import 'package:gym_app/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:gym_app/features/notifications/presentation/notifications_controller.dart';
import 'package:gym_app/features/plan/domain/entities/week_plan.dart';
import 'package:gym_app/features/plan/domain/repositories/week_plan_repository.dart';
import 'package:gym_app/features/plan/domain/usecases/load_week_plan.dart';
import 'package:gym_app/features/plan/presentation/screens/your_plan_screen.dart';
import 'package:gym_app/features/plan/presentation/week_plan_controller.dart';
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
    await (FontLoader('MaterialIcons')
          ..addFont(Future.value(ByteData.view(bytes.buffer))))
        .load();
  }
}

class _Home implements HomeRepository {
  @override
  Future<HomeOverview> load({required DateTime today}) async =>
      const HomeOverview(
        firstName: 'Mahmoud',
        coach: CoachSummary(
            id: 'coach-1', name: 'Ahmed Shawky', headline: 'Strength & Muscle'),
        today: TodayWorkout(
          assignmentId: 'a1',
          workoutId: 'w1',
          title: 'Upper Body — Strength',
          durationMinutes: 60,
          exerciseCount: 6,
        ),
        progress: WeeklyProgress(
            completedDays: 3, targetDays: 4, streakDays: 12, caloriesKcal: 420),
      );
}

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
              exerciseCount: 7),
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

class _BellRepo implements NotificationsRepository {
  @override
  Future<int?> unreadCount() async => 0;

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFonts();
  });

  testWidgets('every tab ends at the bar', (tester) async {
    useStills();
    tester.view.physicalSize = const Size(672, 1456);
    tester.view.devicePixelRatio = 2.0;
    // A phone with a gesture bar: the bar owns that strip, nothing else does.
    tester.view.padding = const FakeViewPadding(top: 24, bottom: 34);
    tester.view.viewPadding = const FakeViewPadding(top: 24, bottom: 34);
    addTearDown(tester.view.reset);

    final today = DateTime(2026, 12, 16, 14, 30);
    final home = HomeController(LoadHomeOverview(_Home()));
    await tester.runAsync(home.load);
    final week = WeekPlanController(LoadWeekPlan(_Week()), clock: () => today);
    await tester.runAsync(week.load);

    const exercises = <CatalogueExercise>[
      CatalogueExercise(
          id: 'e1',
          name: 'barbell bench press',
          nameAr: 'بنش برس بالبار',
          targetMuscle: 'chest',
          bodyPart: 'chest',
          bodyPartAr: 'الصدر',
          equipment: 'barbell'),
      CatalogueExercise(
          id: 'e2',
          name: 'lat pulldown',
          nameAr: 'سحب أمامي',
          targetMuscle: 'lats',
          bodyPart: 'back',
          bodyPartAr: 'الظهر',
          equipment: 'cable'),
      CatalogueExercise(
          id: 'e3',
          name: 'back squat',
          nameAr: 'سكوات خلفي',
          targetMuscle: 'quadriceps',
          bodyPart: 'upper legs',
          bodyPartAr: 'الأرجل',
          equipment: 'barbell'),
    ];

    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: Builder(
        builder: (context) {
          final l = AppLocalizations.of(context);
          return RootShell(
            floatingAction: ChatBubble(onTap: () {}),
            tabs: clientTabs(
              l: l,
              home: clientHomeTab(context,
                  controller: home,
                  bell: NotificationsController(repository: _BellRepo())),
              coaches: const SizedBox.shrink(),
              plan: YourPlanScreen(controller: week, clock: () => today),
              progress: const SizedBox.shrink(),
              library: const AllExercisesScreen(exercises: exercises),
              profile: const SizedBox.shrink(),
            ),
          );
        },
      ),
    ));
    await tester.pumpAndSettle();
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 400)));
    await tester.pumpAndSettle();

    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/shell-bottom-home.png'));

    // The plan tab, then the library tab, both with the same bar underneath.
    await tester.tap(find.byIcon(Icons.assignment_outlined));
    await tester.pumpAndSettle();
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/shell-bottom-plan.png'));

    await tester.tap(find.byIcon(Icons.fitness_center_rounded));
    await tester.pumpAndSettle();
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/shell-bottom-library.png'));
  });
}

/// Serves every image request from the png copies on disk, so a capture draws
/// the same picture on every run instead of waiting on the network.
void useStills() {
  final stills = jsonDecode(File('/tmp/stills/index.json').readAsStringSync())
      as Map<String, dynamic>;
  HttpOverrides.global = StillsOverrides(
      StillsClient({for (final e in stills.entries) e.key: e.value as String}));
  addTearDown(() => HttpOverrides.global = null);
}
