// The plan controller and the week it hands the screen.
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/core/error/app_exception.dart';
import 'package:gym_app/features/plan/domain/entities/week_plan.dart';
import 'package:gym_app/features/plan/domain/repositories/week_plan_repository.dart';
import 'package:gym_app/features/plan/domain/usecases/load_week_plan.dart';
import 'package:gym_app/features/plan/presentation/week_plan_cubit.dart';

class _FakePlan implements WeekPlanRepository {
  _FakePlan({this.plan, this.error});

  final WeekPlan? plan;
  final Object? error;

  @override
  Future<WeekPlan?> current({required DateTime today}) async {
    if (error != null) throw error!;
    return plan;
  }
}

WeekPlan _week() => WeekPlan(
      weekIndex: 2,
      weeks: 4,
      coachName: 'Ahmed Khaled',
      sessions: [
        PlanSession(
          date: DateTime(2026, 12, 14),
          dayOfWeek: 1,
          title: 'Push Day',
          workoutId: 'w1',
          durationMinutes: 45,
          exerciseCount: 4,
        ),
        PlanSession(
          date: DateTime(2026, 12, 15),
          dayOfWeek: 2,
          title: 'Pull Day',
          workoutId: 'w2',
          durationMinutes: 45,
          exerciseCount: 5,
          done: true,
        ),
        PlanSession(date: DateTime(2026, 12, 16), dayOfWeek: 3, label: 'Rest'),
      ],
    );

void main() {
  test('loads the week and highlights the first session not done', () async {
    final controller = WeekPlanCubit(
      LoadWeekPlan(_FakePlan(plan: _week())),
      clock: () => DateTime(2026, 12, 14, 8),
    );
    await controller.load();
    expect(controller.state.plan?.weekIndex, 2);
    expect(controller.state.plan?.nextUp?.title, 'Push Day');
    expect(controller.selectedDay, DateTime(2026, 12, 14));
  });

  test('selecting a day changes what the screen lists', () async {
    final controller = WeekPlanCubit(
      LoadWeekPlan(_FakePlan(plan: _week())),
      clock: () => DateTime(2026, 12, 14, 8),
    );
    await controller.load();
    controller.selectDay(DateTime(2026, 12, 15, 18));
    expect(controller.state.plan?.on(controller.selectedDay).single.done, isTrue);
  });

  test('a session with no duration or exercises has nothing to add', () {
    final rest =
        PlanSession(date: DateTime(2026, 12, 16), dayOfWeek: 3, label: 'Rest');
    // The words belong to the language, so the domain only says whether there
    // is anything to write.
    expect(rest.hasDetails, isFalse);
    expect(rest.isRestDay, isTrue);
  });

  test('a failed read is recorded', () async {
    final controller = WeekPlanCubit(
      LoadWeekPlan(
          _FakePlan(error: const AppException('no plan', code: 'backend'))),
    );
    await controller.load();
    expect(controller.state.plan, isNull);
    expect(controller.state.failure, isA<AppException>());
  });
}
