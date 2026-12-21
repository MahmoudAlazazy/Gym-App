

import '../domain/booked_session.dart';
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

  /// The appointments on his calendar, soonest first.
  Future<List<BookedSession>> bookedSessions();

  /// Books an appointment with a client and returns the row the server kept.
  ///
  /// `workoutId` names the template the client will train; the server takes the
  /// appointment's title from it when none is given.
  Future<BookedSession> scheduleSession({
    required String clientId,
    required DateTime startsAt,
    required DateTime endsAt,
    String? title,
    String? workoutId,
    String? location,
    String? notes,
  });
}
