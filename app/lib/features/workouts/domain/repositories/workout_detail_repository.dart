import '../entities/workout_detail.dart';

/// One assignment with its exercises. The screen asks for this and never for
/// the reader behind it.
abstract interface class WorkoutDetailRepository {
  Future<WorkoutDetail> load(String assignmentId);
}
