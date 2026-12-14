import '../../../../core/result/result.dart';
import '../entities/exercise.dart';
import '../repositories/exercise_repository.dart';

/// Search the catalogue for the coach's picker. Title-casing for display is a
/// UI concern; the raw lowercase name is what gets searched.
class SearchExercises {
  const SearchExercises(this._repository);

  final ExerciseRepository _repository;

  Future<Result<List<Exercise>>> call({
    String? query,
    String? bodyPart,
    String? equipment,
    int limit = 60,
  }) {
    return _repository.search(
      query: query,
      bodyPart: bodyPart,
      equipment: equipment,
      limit: limit,
    );
  }
}
