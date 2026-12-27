import '../entities/exercise_attribution.dart';
import '../repositories/attribution_repository.dart';

class LoadAttributions {
  const LoadAttributions(this._repository);

  final AttributionRepository _repository;

  Future<List<ExerciseAttribution>> call() => _repository.attributions();
}
