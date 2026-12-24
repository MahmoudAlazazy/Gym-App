/// The writes one training session makes.
///
/// The screen that logs a set talks to this, not to the HTTP source behind it:
/// a widget that names `ApiSessionSource` binds itself to the transport, and a
/// second implementation (a fake in a test, an offline-only build) then has to
/// pretend to be an API client. Everything the screen needs is here and nowhere
/// else: start the assignment, log a set, mark an exercise done, finish.
abstract interface class TrainingSession {
  /// Marks the assignment as started. Called once, before the first write.
  Future<void> start(String assignmentId);

  /// Logs one set against the assignment's exercise. A set that cannot be sent
  /// is kept on the device and retried; it is not lost.
  Future<void> logSet({
    required String assignmentId,
    required String exerciseId,
    required int setNumber,
    int? reps,
    double? weightKg,
  });

  /// Marks one exercise done or skipped inside the assignment.
  Future<void> setExerciseStatus({
    required String assignmentId,
    required String exerciseId,
    required String status,
  });

  /// Closes the session.
  Future<void> complete(String assignmentId);
}
