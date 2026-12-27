// The questionnaire controller: merging a step, saving it, and keeping what the
// person picked when the save fails.
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/core/error/app_exception.dart';
import 'package:gym_app/features/onboarding/domain/entities/goal_profile.dart';
import 'package:gym_app/features/onboarding/domain/repositories/goal_profile_repository.dart';
import 'package:gym_app/features/onboarding/domain/usecases/goal_usecases.dart';
import 'package:gym_app/features/onboarding/presentation/goal_profile_cubit.dart';

class _FakeGoals implements GoalProfileRepository {
  _FakeGoals({this.stored, this.error});

  GoalProfile? stored;
  final Object? error;
  GoalAnswers? lastSaved;

  @override
  Future<GoalProfile?> load() async => stored;

  @override
  Future<GoalProfile> save(GoalAnswers answers) async {
    lastSaved = answers;
    if (error != null) throw error!;
    stored = GoalProfile(
      answers: answers,
      createdAt: DateTime(2026, 12, 14),
      completedAt: answers.complete ? DateTime(2026, 12, 14) : null,
    );
    return stored!;
  }
}

void main() {
  test('restores the answers already saved', () async {
    final repo = _FakeGoals(
      stored: GoalProfile(
        answers:
            const GoalAnswers(goal: FitnessGoal.buildMuscle, daysPerWeek: 4),
        createdAt: DateTime(2026, 12, 13),
      ),
    );
    final controller = GoalProfileCubit(load: LoadGoalProfile(repo));
    await controller.restore();
    expect(controller.state.answers.goal, FitnessGoal.buildMuscle);
    expect(controller.state.answers.daysPerWeek, 4);
    expect(controller.state.isComplete, isFalse);
  });

  test('a step is merged with what was answered before it is saved', () async {
    final repo = _FakeGoals();
    final controller = GoalProfileCubit(save: SaveGoalAnswers(repo));
    await controller.saveStep(const GoalAnswers(goal: FitnessGoal.loseWeight));
    await controller.saveStep(const GoalAnswers(daysPerWeek: 3));
    expect(repo.lastSaved?.goal, FitnessGoal.loseWeight);
    expect(repo.lastSaved?.daysPerWeek, 3);
    expect(controller.state.answers.goal, FitnessGoal.loseWeight);
    expect(controller.state.answers.daysPerWeek, 3);
  });

  test('the last step marks the questionnaire complete', () async {
    final repo = _FakeGoals();
    final controller = GoalProfileCubit(save: SaveGoalAnswers(repo));
    await controller.saveStep(
        const GoalAnswers(goal: FitnessGoal.getInShape, complete: true));
    expect(controller.state.isComplete, isTrue);
    expect(controller.state.completedAt, isNotNull);
  });

  test('a failed save keeps the answers and records the error', () async {
    final repo = _FakeGoals(
        error: const AppException('permission denied', code: '42501'));
    final controller = GoalProfileCubit(save: SaveGoalAnswers(repo));
    final ok = await controller
        .saveStep(const GoalAnswers(experience: ExperienceLevel.advanced));
    expect(ok, isFalse);
    expect(controller.state.answers.experience, ExperienceLevel.advanced);
    expect(controller.state.isComplete, isFalse);
    expect(controller.state.failure, isA<AppException>());
  });

  test('a step merges rather than replacing what was answered before it', () {
    const first = GoalAnswers(goal: FitnessGoal.buildMuscle);
    final merged = first.merge(const GoalAnswers(daysPerWeek: 5));
    expect(merged.goal, FitnessGoal.buildMuscle);
    expect(merged.daysPerWeek, 5);
    expect(merged.age, isNull);
  });
}
