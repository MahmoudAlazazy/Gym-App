import '../../../../core/error/app_exception.dart';
import '../../domain/entities/workout_detail.dart';
import '../../domain/repositories/workout_detail_repository.dart';
import '../datasources/api_workout_detail_source.dart';

class WorkoutDetailRepositoryImpl implements WorkoutDetailRepository {
  const WorkoutDetailRepositoryImpl(this._remote);

  final ApiWorkoutDetailSource _remote;

  @override
  Future<WorkoutDetail> load(String assignmentId) async {
    try {
      return await _remote.load(assignmentId);
    } on AppException {
      rethrow;
    } catch (e) {
      throw AppException(e.toString(), code: 'unknown');
    }
  }
}
