import '../../../../core/result/result.dart';
import '../entities/workout_detail.dart';
import '../repositories/workout_detail_repository.dart';

/// The session the client opened, with the exercises the coach prescribed.
class LoadWorkoutDetail {
  const LoadWorkoutDetail(this._repository);

  final WorkoutDetailRepository _repository;

  Future<Result<WorkoutDetail>> call(String assignmentId) =>
      Result.guard(() => _repository.load(assignmentId));
}
