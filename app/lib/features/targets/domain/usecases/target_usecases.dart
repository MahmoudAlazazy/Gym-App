import '../entities/nutrition_target.dart';
import '../entities/target_suggestion.dart';
import '../repositories/targets_repository.dart';

class LoadCurrentTarget {
  const LoadCurrentTarget(this._repository);

  final TargetsRepository _repository;

  Future<NutritionTarget?> call(String clientId) => _repository.current(clientId);
}

class SuggestTargets {
  const SuggestTargets(this._repository);

  final TargetsRepository _repository;

  Future<NutritionTarget> call(String clientId, TargetSuggestion suggestion) =>
      _repository.suggest(clientId, suggestion);
}

class ApproveTargets {
  const ApproveTargets(this._repository);

  final TargetsRepository _repository;

  Future<NutritionTarget> call({
    required String id,
    required int energyKcal,
    required int proteinG,
    required int carbG,
    required int fatG,
  }) =>
      _repository.approve(
        id: id,
        energyKcal: energyKcal,
        proteinG: proteinG,
        carbG: carbG,
        fatG: fatG,
      );
}
