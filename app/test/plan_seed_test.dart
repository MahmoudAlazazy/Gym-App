// What the plan builder starts from, given the client's answers.
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/features/onboarding/domain/entities/goal_profile.dart';
import 'package:gym_app/features/workouts/domain/plan_seed.dart';

GoalProfile _profile({
  ExperienceLevel? level = ExperienceLevel.intermediate,
  int? days = 4,
  TrainingEnvironment? place = TrainingEnvironment.gym,
}) =>
    GoalProfile(
      createdAt: DateTime(2026, 12, 10),
      completedAt: DateTime(2026, 12, 10),
      answers: GoalAnswers(
        goal: FitnessGoal.buildMuscle,
        experience: level,
        daysPerWeek: days,
        environment: place,
        complete: true,
      ),
    );

void main() {
  test('a client with answers gives the builder a title and a starting set',
      () {
    final seed = PlanSeed.fromGoalProfile(_profile())!;
    expect(seed.title, 'Build muscle - 4 day block');
    expect(seed.sets, 4);
    expect(seed.reps, 10);
    expect(seed.restSeconds, 75);
    expect(seed.summary,
        'From his answers: Build muscle - at the gym - 4 days a week');
  });

  test('a beginner starts lighter, an advanced client heavier', () {
    final beginner =
        PlanSeed.fromGoalProfile(_profile(level: ExperienceLevel.beginner))!;
    final advanced =
        PlanSeed.fromGoalProfile(_profile(level: ExperienceLevel.advanced))!;
    expect((beginner.sets, beginner.reps, beginner.restSeconds), (3, 12, 90));
    expect((advanced.sets, advanced.reps, advanced.restSeconds), (5, 8, 60));
  });

  test('a client who has not answered opens a blank builder, not a guess', () {
    expect(PlanSeed.fromGoalProfile(null), isNull);
    final noGoal = GoalProfile(
      createdAt: DateTime(2026, 12, 10),
      answers: const GoalAnswers(daysPerWeek: 3),
    );
    expect(PlanSeed.fromGoalProfile(noGoal), isNull);
  });

  test('the line leaves out what he did not answer', () {
    final seed = PlanSeed.fromGoalProfile(_profile(days: null, place: null))!;
    expect(seed.title, 'Build muscle');
    expect(seed.summary, 'From his answers: Build muscle');
  });
}
