import '../../../../core/result/result.dart';
import '../entities/workout_draft.dart';

/// The coach's authoring side: workouts, programs, and sending a program.
abstract interface class WorkoutRepository {
  Future<Result<String>> createWorkout(WorkoutDraft draft);

  Future<Result<List<({String id, String title, int exerciseCount})>>> myWorkouts();

  Future<Result<String>> createProgram(ProgramDraft draft);

  /// Assigns a program to a client from a start date and marks it sent.
  Future<Result<void>> assignProgram({
    required String programId,
    required String clientId,
    required DateTime startDate,
    String? note,
  });
}
