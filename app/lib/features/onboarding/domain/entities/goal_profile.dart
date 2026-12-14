/// The answers the questionnaire collects after sign-up.
///
/// The database keeps the spelling in [dbValue]; the app never sends a label.
enum FitnessGoal {
  loseWeight('lose_weight'),
  buildMuscle('build_muscle'),
  getInShape('get_in_shape'),
  generalFitness('general_fitness');

  const FitnessGoal(this.dbValue);

  final String dbValue;

  static FitnessGoal? parse(String? raw) {
    for (final goal in values) {
      if (goal.dbValue == raw) return goal;
    }
    return null;
  }
}

enum ExperienceLevel {
  beginner('beginner'),
  intermediate('intermediate'),
  advanced('advanced');

  const ExperienceLevel(this.dbValue);

  final String dbValue;

  static ExperienceLevel? parse(String? raw) {
    for (final level in values) {
      if (level.dbValue == raw) return level;
    }
    return null;
  }
}

enum TrainingEnvironment {
  gym('gym'),
  home('home');

  const TrainingEnvironment(this.dbValue);

  final String dbValue;

  static TrainingEnvironment? parse(String? raw) {
    for (final environment in values) {
      if (environment.dbValue == raw) return environment;
    }
    return null;
  }
}

/// One step's worth of answers. Every field is optional because each screen
/// sends only what it collected, and the database keeps the rest.
class GoalAnswers {
  const GoalAnswers({
    this.goal,
    this.weightKg,
    this.heightCm,
    this.age,
    this.experience,
    this.daysPerWeek,
    this.environment,
    this.injuries,
    this.preferredTime,
    this.complete = false,
  });

  final FitnessGoal? goal;
  final double? weightKg;
  final double? heightCm;
  final int? age;
  final ExperienceLevel? experience;
  final int? daysPerWeek;
  final TrainingEnvironment? environment;
  final String? injuries;
  final String? preferredTime;

  /// Marks the questionnaire finished, so the coach's side knows the answers
  /// are complete and not a half-filled draft.
  final bool complete;

  GoalAnswers merge(GoalAnswers other) => GoalAnswers(
        goal: other.goal ?? goal,
        weightKg: other.weightKg ?? weightKg,
        heightCm: other.heightCm ?? heightCm,
        age: other.age ?? age,
        experience: other.experience ?? experience,
        daysPerWeek: other.daysPerWeek ?? daysPerWeek,
        environment: other.environment ?? environment,
        injuries: other.injuries ?? injuries,
        preferredTime: other.preferredTime ?? preferredTime,
        complete: complete || other.complete,
      );

}

/// One row of `public.client_goal_profiles`, the current one when read back.
class GoalProfile {
  const GoalProfile({
    required this.answers,
    required this.createdAt,
    this.completedAt,
  });

  final GoalAnswers answers;

  /// When this set of answers was saved. The newest row is the current one.
  final DateTime createdAt;

  /// Null on a draft: the questionnaire was not finished.
  final DateTime? completedAt;

  bool get isComplete => completedAt != null;
}
