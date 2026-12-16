import '../entities/nutrition_target.dart';
import '../entities/targets_view.dart';
import '../entities/target_suggestion.dart';
import '../repositories/targets_repository.dart';

class LoadCurrentTarget {
  const LoadCurrentTarget(this._repository);

  final TargetsRepository _repository;

  Future<TargetsView> call(String clientId) => _repository.current(clientId);
}

class SuggestTargets {
  const SuggestTargets(this._repository);

  final TargetsRepository _repository;

  Future<NutritionTarget> call(String clientId, TargetSuggestion suggestion) =>
      _repository.suggest(clientId, suggestion);
}

class AcceptTargets {
  const AcceptTargets(this._repository);

  final TargetsRepository _repository;

  Future<NutritionTarget> call({
    required int energyKcal,
    required int proteinG,
    required int carbG,
    required int fatG,
  }) =>
      _repository.accept(
        energyKcal: energyKcal,
        proteinG: proteinG,
        carbG: carbG,
        fatG: fatG,
      );
}
