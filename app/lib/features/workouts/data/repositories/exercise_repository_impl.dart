import '../../../../core/result/result.dart';
import '../../domain/entities/exercise.dart';
import '../../domain/repositories/exercise_repository.dart';
import '../datasources/exercise_remote_data_source.dart';

class ExerciseRepositoryImpl implements ExerciseRepository {
  const ExerciseRepositoryImpl(this._remote);

  final ExerciseRemoteDataSource _remote;

  @override
  Future<Result<List<Exercise>>> search({
    String? query,
    String? bodyPart,
    String? equipment,
    int limit = 60,
  }) {
    return Result.guard(() => _remote.search(
          query: query,
          bodyPart: bodyPart,
          equipment: equipment,
          limit: limit,
        ));
  }

  @override
  Future<Result<Exercise>> byId(String id) =>
      Result.guard(() => _remote.byId(id));

  @override
  Future<Result<({List<String> bodyParts, List<String> equipment})>>
      filters() => Result.guard(_remote.filters);
}
