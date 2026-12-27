import '../entities/exercise_attribution.dart';

/// Who the exercise data belongs to.
abstract interface class AttributionRepository {
  Future<List<ExerciseAttribution>> attributions();
}
