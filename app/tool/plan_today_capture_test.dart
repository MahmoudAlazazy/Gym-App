// YOUR PLAN on a known day: Wednesday 16 December 2026, with Monday's session
// done, today's on the card and Friday's still ahead.
//
//   flutter test --no-pub tool/plan_today_capture_test.dart --update-goldens
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/features/plan/domain/entities/week_plan.dart';
import 'package:gym_app/features/plan/domain/repositories/week_plan_repository.dart';
import 'package:gym_app/features/plan/domain/usecases/load_week_plan.dart';
import 'package:gym_app/features/plan/presentation/screens/your_plan_screen.dart';
import 'package:gym_app/features/plan/presentation/week_plan_controller.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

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
              durationMinutes: 45,
              exerciseCount: 6,
              done: true),
          PlanSession(
              date: DateTime(2026, 12, 16),
              dayOfWeek: 3,
              title: 'Shoulders & Arms',
              workoutId: 'w2',
              durationMinutes: 50,
              exerciseCount: 7,
              muscles: const ['shoulders', 'biceps']),
          PlanSession(
              date: DateTime(2026, 12, 18),
              dayOfWeek: 5,
              title: 'Pull — Back & Biceps',
              workoutId: 'w3',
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
  setUpAll(_loadFonts);

  testWidgets('your plan on Wednesday the 16th', (tester) async {
    tester.view.physicalSize = const Size(824, 1784);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    final today = DateTime(2026, 12, 16, 14, 30);

    for (final code in const ['ar', 'en']) {
      final controller =
          WeekPlanController(LoadWeekPlan(_Week()), clock: () => today);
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
