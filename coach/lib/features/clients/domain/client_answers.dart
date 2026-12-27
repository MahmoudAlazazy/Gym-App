/// What the client answered in the questionnaire, read from the current row of
/// `client_goal_profiles`. Null on every field he skipped.
class ClientAnswers {
  const ClientAnswers({
    this.goal,
    this.experience,
    this.daysPerWeek,
    this.environment,
    this.weightKg,
    this.heightCm,
    this.age,
    this.injuries,
    this.preferredTime,
    this.completed = false,
  });

  /// Database spellings, kept as they are so the screen and the database cannot
  /// disagree: 'lose_weight', 'build_muscle', 'get_in_shape', 'general_fitness'.
  final String? goal;

  /// 'beginner', 'intermediate', 'advanced'.
  final String? experience;

  final int? daysPerWeek;

  /// 'gym' or 'home'.
  final String? environment;

  final double? weightKg;
  final double? heightCm;
  final int? age;
  final String? injuries;

  /// 'morning', 'afternoon' or 'evening'.
  final String? preferredTime;

  /// False while the questionnaire is still a draft.
  final bool completed;
}
