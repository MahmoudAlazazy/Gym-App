import '../../../../core/result/result.dart';

/// The client's side: what was assigned to him, and what he actually did.
abstract interface class SessionRepository {
  Future<Result<List<AssignedSession>>> myAssignments({int limit = 30});

  /// Records one logged set.
  Future<Result<void>> logSet({
    required String assignmentId,
    required String workoutExerciseId,
    required int setNumber,
    int? reps,
    double? weightKg,
    bool skipped = false,
  });

  /// Marks an exercise done or skipped for this assignment.
  Future<Result<void>> setExerciseStatus({
    required String assignmentId,
    required String workoutExerciseId,
    required String status, // pending | done | skipped
  });
}

class AssignedSession {
  const AssignedSession({
    required this.assignmentId,
    required this.workoutId,
    required this.title,
    required this.scheduledFor,
    required this.status,
    this.exercises = const [],
  });

  final String assignmentId;
  final String workoutId;
  final String title;
  final DateTime scheduledFor;
  final String status;
  final List<AssignedExercise> exercises;
}

class AssignedExercise {
  const AssignedExercise({
    required this.id,
    required this.name,
    required this.sets,
    required this.reps,
    required this.restSeconds,
    this.catalogueId,
    this.mediaUrl,
  });

  final String id;
  final String name;
  final int sets;
  final String reps;
  final int restSeconds;
  final String? catalogueId;
  final String? mediaUrl;
}
