

import '../domain/coach_session.dart';

/// The coach's sessions: a `workouts` row and its exercises.
abstract class SessionsRepository {
  Future<List<CoachSession>> loadSessions();

  Future<CoachSession> loadSession(String id);

  /// Creates or replaces a session and returns its id.
  Future<String> saveSession({
    String? id,
    required String title,
    String? description,
    required String level,
    int? durationMinutes,
    required List<SessionExercise> exercises,
  });

  Future<void> deleteSession(String id);
}
