import '../../../../core/result/result.dart';
import '../../domain/entities/workout_draft.dart';
import '../../domain/repositories/workout_repository.dart';
import '../datasources/workout_remote_data_source.dart';

class WorkoutRepositoryImpl implements WorkoutRepository {
  const WorkoutRepositoryImpl(this._remote);

  final WorkoutRemoteDataSource _remote;

  @override
  Future<Result<String>> createWorkout(WorkoutDraft draft) =>
      Result.guard(() => _remote.createWorkout(draft));

  @override
  Future<Result<List<({String id, String title, int exerciseCount})>>> myWorkouts() =>
      Result.guard(_remote.myWorkouts);

  @override
  Future<Result<String>> createProgram(ProgramDraft draft) =>
      Result.guard(() => _remote.createProgram(draft));

  @override
  Future<Result<void>> assignProgram({
    required String programId,
    required String clientId,
    required DateTime startDate,
    String? note,
  }) {
    return Result.guard(() => _remote.assignProgram(
          programId: programId,
          clientId: clientId,
          startDate: startDate,
          note: note,
        ));
  }
}
