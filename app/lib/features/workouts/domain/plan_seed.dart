import '../../onboarding/domain/entities/goal_profile.dart';

/// What the coach's plan builder starts from when he opens it for a client.
///
/// It is a starting point, not a program: the coach still writes every session.
/// The numbers below are ours, chosen so a new block opens with something sane
/// for the level the client stated, and every one of them is a field he can
/// change.
class PlanSeed {
  const PlanSeed({
    required this.title,
    required this.sets,
    required this.reps,
    required this.restSeconds,
    required this.goalLabel,
    this.daysPerWeek,
    this.environment,
  });

  /// Null when the client has not answered anything: the builder then opens
  /// blank, as it did before, instead of pretending to know his goal.
  static PlanSeed? fromGoalProfile(GoalProfile? profile) {
    if (profile == null) return null;
    final answers = profile.answers;
    final goal = answers.goal;
    if (goal == null) return null;

    final level = answers.experience ?? ExperienceLevel.beginner;
    final (sets, reps, rest) = switch (level) {
      ExperienceLevel.beginner => (3, 12, 90),
      ExperienceLevel.intermediate => (4, 10, 75),
      ExperienceLevel.advanced => (5, 8, 60),
    };
    final goalLabel = _goalLabel(goal);
    final days = answers.daysPerWeek;

    return PlanSeed(
      title: days == null ? goalLabel : '$goalLabel - $days day block',
      sets: sets,
      reps: reps,
      restSeconds: rest,
      goalLabel: goalLabel,
      daysPerWeek: days,
      environment: answers.environment,
    );
  }

  final String title;
  final int sets;
  final int reps;
  final int restSeconds;
  final String goalLabel;
  final int? daysPerWeek;
  final TrainingEnvironment? environment;

  /// One line for the builder header: what the client said, in his words.
  String get summary {
    final parts = <String>[
      goalLabel,
      if (environment != null) _placeLabel(environment!),
      if (daysPerWeek != null) '$daysPerWeek days a week',
    ];
    return 'From his answers: ${parts.join(' - ')}';
  }

  static String _goalLabel(FitnessGoal goal) => switch (goal) {
        FitnessGoal.loseWeight => 'Lose weight',
        FitnessGoal.buildMuscle => 'Build muscle',
        FitnessGoal.getInShape => 'Get in shape',
        FitnessGoal.generalFitness => 'General fitness',
      };

  static String _placeLabel(TrainingEnvironment environment) =>
      switch (environment) {
        TrainingEnvironment.gym => 'at the gym',
        TrainingEnvironment.home => 'at home',
      };
}
