
import '../domain/coach_session.dart';

/// Putting a session on a client's calendar.
abstract class AssignmentsRepository {
  Future<List<Assignment>> loadForDay(DateTime day);

  Future<List<Assignment>> loadUpcoming({int limit = 20});

  Future<void> assign({
    required String clientId,
    required String workoutId,
    DateTime? date,
    String? programId,
  });
}
