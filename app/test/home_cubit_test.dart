// The home controller: one read, the failure kept, and the demo case.
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/core/error/app_exception.dart';
import 'package:gym_app/features/home/domain/entities/home_overview.dart';
import 'package:gym_app/features/home/domain/repositories/home_repository.dart';
import 'package:gym_app/features/home/domain/usecases/load_home_overview.dart';
import 'package:gym_app/features/home/presentation/home_cubit.dart';

class _FakeHome implements HomeRepository {
  _FakeHome({this.error});

  final Object? error;
  DateTime? askedFor;

  @override
  Future<HomeOverview> load({required DateTime today}) async {
    askedFor = today;
    if (error != null) throw error!;
    return const HomeOverview(
      firstName: 'Mahmoud',
      coach: CoachSummary(id: 'c1', name: 'Ahmed Khaled'),
      today: TodayWorkout(
        assignmentId: 'a1',
        workoutId: 'w1',
        title: 'Push Day',
        durationMinutes: 45,
        exerciseCount: 4,
      ),
      progress: WeeklyProgress(completedDays: 3, targetDays: 4, streakDays: 6),
    );
  }
}

void main() {
  test('loads the overview for the day the clock gives it', () async {
    final repo = _FakeHome();
    final controller = HomeCubit(
      LoadHomeOverview(repo),
      clock: () => DateTime(2026, 12, 14, 9, 30),
    );
    await controller.load();
    expect(repo.askedFor, DateTime(2026, 12, 14, 9, 30));
    expect(controller.state.overview?.today?.title, 'Push Day');
    expect(controller.state.overview?.progress.completedDays, 3);
  });

  test('the progress fraction is null when there is no target', () async {
    const progress = WeeklyProgress(completedDays: 3);
    expect(progress.fraction, isNull);
    const withTarget = WeeklyProgress(completedDays: 3, targetDays: 4);
    expect(withTarget.fraction, 0.75);
    const overTarget = WeeklyProgress(completedDays: 9, targetDays: 4);
    expect(overTarget.fraction, 1.0);
  });

  test('a failed read is recorded and leaves no overview', () async {
    final controller = HomeCubit(
      LoadHomeOverview(
          _FakeHome(error: const AppException('boom', code: 'backend'))),
    );
    await controller.load();
    expect(controller.state.overview, isNull);
    expect(controller.state.failure, isA<AppException>());
  });

  test('with no use case it reports demo', () async {
    final controller = HomeCubit(null);
    expect(controller.isDemo, isTrue);
    await controller.load();
    expect(controller.state.overview, isNull);
    expect(controller.state.busy, isFalse);
  });
}
