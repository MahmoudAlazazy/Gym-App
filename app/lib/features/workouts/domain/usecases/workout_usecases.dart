import '../../../../core/result/result.dart';
import '../entities/workout_draft.dart';
import '../repositories/session_repository.dart';
import '../repositories/workout_repository.dart';

/// The coach writes a workout and its exercises.
class CreateWorkout {
  const CreateWorkout(this._repository);

  final WorkoutRepository _repository;

  Future<Result<String>> call(WorkoutDraft draft) =>
      _repository.createWorkout(draft);
}

/// The coach's own workouts, for the picker.
class LoadMyWorkouts {
  const LoadMyWorkouts(this._repository);

  final WorkoutRepository _repository;

  Future<Result<List<({String id, String title, int exerciseCount})>>> call() =>
      _repository.myWorkouts();
}

/// The coach writes a program and sends it to a client.
class CreateProgram {
  const CreateProgram(this._repository);

  final WorkoutRepository _repository;

  Future<Result<String>> call(ProgramDraft draft) =>
      _repository.createProgram(draft);
}

/// One logged set from the client's session.
class LogSet {
  const LogSet(this._repository);

  final SessionRepository _repository;

  Future<Result<void>> call({
    required String assignmentId,
    required String workoutExerciseId,
    required int setNumber,
    int? reps,
    double? weightKg,
    bool skipped = false,
  }) =>
      _repository.logSet(
        assignmentId: assignmentId,
        workoutExerciseId: workoutExerciseId,
        setNumber: setNumber,
        reps: reps,
        weightKg: weightKg,
        skipped: skipped,
      );
}

/// Marks one exercise done or skipped for an assignment.
class SetExerciseStatus {
  const SetExerciseStatus(this._repository);

  final SessionRepository _repository;

  Future<Result<void>> call({
    required String assignmentId,
    required String workoutExerciseId,
    required String status,
  }) =>
      _repository.setExerciseStatus(
        assignmentId: assignmentId,
        workoutExerciseId: workoutExerciseId,
        status: status,
      );
}
