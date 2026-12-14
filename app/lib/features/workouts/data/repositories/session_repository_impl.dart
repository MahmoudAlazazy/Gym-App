import '../../../../core/result/result.dart';
import '../../domain/repositories/session_repository.dart';
import '../datasources/workout_remote_data_source.dart';

class SessionRepositoryImpl implements SessionRepository {
  const SessionRepositoryImpl(this._remote);

  final WorkoutRemoteDataSource _remote;

  @override
  Future<Result<List<AssignedSession>>> myAssignments({int limit = 30}) =>
      Result.guard(() => _remote.myAssignments(limit: limit));

  @override
  Future<Result<void>> logSet({
    required String assignmentId,
    required String workoutExerciseId,
    required int setNumber,
    int? reps,
    double? weightKg,
    bool skipped = false,
  }) {
    return Result.guard(() => _remote.logSet(
          assignmentId: assignmentId,
          workoutExerciseId: workoutExerciseId,
          setNumber: setNumber,
          reps: reps,
          weightKg: weightKg,
          skipped: skipped,
        ));
  }

  @override
  Future<Result<void>> setExerciseStatus({
    required String assignmentId,
    required String workoutExerciseId,
    required String status,
  }) {
    return Result.guard(() => _remote.setExerciseStatus(
          assignmentId: assignmentId,
          workoutExerciseId: workoutExerciseId,
          status: status,
        ));
  }
}
