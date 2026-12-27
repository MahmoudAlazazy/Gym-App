import '../entities/goal_profile.dart';

/// The client's own questionnaire answers.
abstract interface class GoalProfileRepository {
  /// Null when the person has never answered anything.
  Future<GoalProfile?> load();

  /// Saves one step and returns the row as the database now holds it.
  Future<GoalProfile> save(GoalAnswers answers);
}
