import '../entities/goal_profile.dart';
import '../repositories/goal_profile_repository.dart';

class LoadGoalProfile {
  const LoadGoalProfile(this._repository);

  final GoalProfileRepository _repository;

  Future<GoalProfile?> call() => _repository.load();
}

/// Saves the answers from one questionnaire step.
class SaveGoalAnswers {
  const SaveGoalAnswers(this._repository);

  final GoalProfileRepository _repository;

  Future<GoalProfile> call(GoalAnswers answers) => _repository.save(answers);
}
