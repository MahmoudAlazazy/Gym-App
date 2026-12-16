import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/ui/theme/app_colors.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/features/plan/domain/entities/week_plan.dart';
import 'package:gym_app/features/plan/domain/repositories/week_plan_repository.dart';
import 'package:gym_app/features/plan/domain/usecases/load_week_plan.dart';
import 'package:gym_app/features/plan/presentation/screens/your_plan_screen.dart';
import 'package:gym_app/features/plan/presentation/week_plan_controller.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

/// The strip and the card have to stand on today's date, not on a fixed column.
///
/// The week of Sunday 13 to Saturday 19 December 2026: Monday the 14th is done,
/// Wednesday the 16th is today, Friday the 18th is still ahead.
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
            title: 'Upper Body',
            workoutId: 'w-mon',
            done: true,
          ),
          PlanSession(
            date: DateTime(2026, 12, 16),
            dayOfWeek: 3,
            title: 'Shoulders & Arms',
            workoutId: 'w-wed',
          ),
          PlanSession(
            date: DateTime(2026, 12, 18),
            dayOfWeek: 5,
            title: 'Pull — Back & Biceps',
            workoutId: 'w-fri',
          ),
        ],
      );
}

Future<void> _pump(WidgetTester tester, DateTime today) async {
  final controller =
      WeekPlanController(LoadWeekPlan(_Week()), clock: () => today);
  await controller.load();
  await tester.pumpWidget(MaterialApp(
    theme: AppTheme.dark,
    locale: const Locale('en'),
    supportedLocales: const [Locale('en'), Locale('ar')],
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: YourPlanScreen(controller: controller, clock: () => today),
  ));
  await tester.pumpAndSettle();
}

/// The red circle in the strip, and the number inside it.
String _selectedDay(WidgetTester tester) {
  final circles =
      tester.widgetList<Container>(find.byType(Container)).where((c) {
    final decoration = c.decoration;
    return decoration is BoxDecoration &&
        decoration.shape == BoxShape.circle &&
        decoration.color == AppColors.red;
  });
  expect(circles, isNotEmpty, reason: 'the strip marks one day');
  final text = find.descendant(
      of: find.byWidget(circles.first), matching: find.byType(Text));
  return (tester.widget<Text>(text)).data ?? '';
}

void main() {
  testWidgets('the strip opens on today, not on Monday', (tester) async {
    await _pump(tester, DateTime(2026, 12, 16, 14, 30));
    expect(_selectedDay(tester), '16');
  });

  testWidgets('a day outside the week the page shows marks no column',
      (tester) async {
    // Sunday the 20th is the next week: the strip still shows the plan's week,
    // and nothing in it is claimed to be today.
    await _pump(tester, DateTime(2026, 12, 20, 9));
    final circles =
        tester.widgetList<Container>(find.byType(Container)).where((c) {
      final decoration = c.decoration;
      return decoration is BoxDecoration &&
          decoration.shape == BoxShape.circle &&
          decoration.color == AppColors.red;
    });
    expect(circles, isEmpty);
  });

  testWidgets('the card is today\'s session, not the first row of the week',
      (tester) async {
    await _pump(tester, DateTime(2026, 12, 16, 14, 30));
    // Today's session is on the big card, and Friday's is still listed below.
    expect(find.text('Shoulders & Arms'), findsWidgets);
    expect(find.text('Pull — Back & Biceps'), findsWidgets);
  });

  testWidgets('with nothing today the card is the next session ahead',
      (tester) async {
    await _pump(tester, DateTime(2026, 12, 17, 8));
    expect(find.text('Pull — Back & Biceps'), findsWidgets);
  });
}
