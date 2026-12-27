import '../../../../core/network/api_client.dart';
import '../../domain/repositories/training_session.dart';
import '../pending_set_queue.dart';

/// The writes a client makes while he trains: he starts the assigned session,
/// logs each set he actually did, and finishes it.
///
/// Three calls the API already had and nothing in the app called:
/// `POST /api/client/workouts/:id/start`, `.../logs`, `.../complete`, where the
/// id is the assignment he was given.
class ApiSessionSource implements TrainingSession {
  const ApiSessionSource(this._api, {PendingSetQueue? pendingSets})
      : _pendingSets = pendingSets;

  final ApiClient _api;

  /// Sets ticked while the server was unreachable. Null in a test that only
  /// wants to see the requests.
  final PendingSetQueue? _pendingSets;

  @override
  Future<void> start(String assignmentId) async {
    await _api.post('/api/v1/client/workouts/$assignmentId/start');
    // A session opening is the first moment the phone is likely to be online
    // again: anything left over from the last one goes now.
    await flushPendingSets();
  }

  /// Retries the sets that are waiting on the device. Returns how many landed.
  Future<int> flushPendingSets() async {
    final queue = _pendingSets;
    if (queue == null) return 0;
    return queue.flush((set) => _postSet(set));
  }

  @override
  Future<void> logSet({
    required String assignmentId,
    required String exerciseId,
    required int setNumber,
    int? reps,
    double? weightKg,
  }) async {
    final set = PendingSet(
      assignmentId: assignmentId,
      exerciseId: exerciseId,
      setNumber: setNumber,
      reps: reps,
      weightKg: weightKg,
    );
    final queue = _pendingSets;
    if (queue == null) {
      await _postSet(set);
      return;
    }
    try {
      await _postSet(set);
      // The same set may have been waiting from an earlier attempt.
      await queue.remove(set.key);
      // One write that lands is the cheapest proof the connection is back.
      await flushPendingSets();
    } catch (_) {
      // The set is not lost: it stays on the device and goes out with the next
      // attempt. The API upserts on (assignment, exercise, set_number), so a
      // retry that crosses a slow success cannot double the row.
      await queue.add(set);
    }
  }

  Future<void> _postSet(PendingSet set) =>
      _api.post('/api/v1/client/workouts/${set.assignmentId}/logs', body: {
        'exercise_id': set.exerciseId,
        'set_number': set.setNumber,
        if (set.reps != null) 'reps': set.reps,
        if (set.weightKg != null) 'weight_kg': set.weightKg,
      });

  @override
  Future<void> complete(String assignmentId) =>
      _api.post('/api/v1/client/workouts/$assignmentId/complete');

  /// Marks one exercise done or skipped inside the assignment. The API keeps
  /// this per exercise, so a tick on the plan survives closing the app.
  @override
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
