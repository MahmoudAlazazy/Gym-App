import '../../../../core/network/api_client.dart';

/// The writes a client makes while he trains: he starts the assigned session,
/// logs each set he actually did, and finishes it.
///
/// Three calls the API already had and nothing in the app called:
/// `POST /api/client/workouts/:id/start`, `.../logs`, `.../complete`, where the
/// id is the assignment he was given.
class ApiSessionSource {
  const ApiSessionSource(this._api);

  final ApiClient _api;

  Future<void> start(String assignmentId) =>
      _api.post('/api/v1/client/workouts/$assignmentId/start');

  Future<void> logSet({
    required String assignmentId,
    required String exerciseId,
    required int setNumber,
    int? reps,
    double? weightKg,
  }) =>
      _api.post('/api/v1/client/workouts/$assignmentId/logs', body: {
        'exercise_id': exerciseId,
        'set_number': setNumber,
        if (reps != null) 'reps': reps,
        if (weightKg != null) 'weight_kg': weightKg,
      });

  Future<void> complete(String assignmentId) =>
      _api.post('/api/v1/client/workouts/$assignmentId/complete');

  /// Marks one exercise done or skipped inside the assignment. The API keeps
  /// this per exercise, so a tick on the plan survives closing the app.
  Future<void> setExerciseStatus({
    required String assignmentId,
    required String exerciseId,
    required String status,
  }) =>
      _api.post(
        '/api/v1/client/workouts/$assignmentId/exercises/$exerciseId/status',
        body: {'status': status},
      );
}
