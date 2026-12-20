import 'package:fit_club_coach/core/utils/app_clock.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/data/write_result.dart';

import '../../../core/error/app_exception.dart';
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

class SupabaseSessionsRepository implements SessionsRepository {
  SupabaseSessionsRepository(this._db);

  final SupabaseClient _db;

  String get _coachId {
    final id = _db.auth.currentUser?.id;
    if (id == null) {
      throw const AppException('Your session ended. Sign in again.', code: 'session_expired');
    }
    return id;
  }

  @override
  Future<List<CoachSession>> loadSessions() async {
    final coachId = _coachId;
    final rows = await _db
        .from('workouts')
        .select('id, title, description, level, duration_minutes')
        .eq('coach_id', coachId)
        .order('created_at', ascending: false);
    if (rows.isEmpty) return const [];

    final ids = [for (final row in rows) row['id'] as String];
    final results = await Future.wait<Object?>([
      _db
          .from('workout_exercises')
          .select('workout_id, name, sets, reps, rest_seconds, target_muscle, notes, position_index')
          .inFilter('workout_id', ids)
          .order('position_index'),
      _db
          .from('workout_assignments')
          .select('workout_id, scheduled_for')
          .eq('coach_id', coachId)
          .inFilter('workout_id', ids),
    ]);
    final exercises = results[0] as List<Map<String, dynamic>>;
    final assignments = results[1] as List<Map<String, dynamic>>;

    final today = AppClock.now();
    final monday = DateTime(today.year, today.month, today.day)
        .subtract(Duration(days: today.weekday - 1));

    return [
      for (final row in rows)
        CoachSession(
          id: row['id'] as String,
          title: row['title'] as String,
          description: row['description'] as String?,
          level: (row['level'] as String?) ?? 'intermediate',
          durationMinutes: (row['duration_minutes'] as num?)?.toInt(),
          exercises: [
            for (final e in exercises)
              if (e['workout_id'] == row['id'])
                SessionExercise(
                  name: e['name'] as String,
                  sets: (e['sets'] as num?)?.toInt() ?? 3,
                  reps: (e['reps'] as String?) ?? '10',
                  restSeconds: (e['rest_seconds'] as num?)?.toInt() ?? 60,
                  targetMuscle: e['target_muscle'] as String?,
                  notes: e['notes'] as String?,
                ),
          ],
          assignedThisWeek: assignments.where((a) {
            if (a['workout_id'] != row['id']) return false;
            final date = DateTime.tryParse((a['scheduled_for'] as String?) ?? '');
            return date != null && !date.isBefore(monday);
          }).length,
        ),
    ];
  }

  @override
  Future<CoachSession> loadSession(String id) async {
    final all = await loadSessions();
    return all.firstWhere((s) => s.id == id);
  }

  @override
  Future<String> saveSession({
    String? id,
    required String title,
    String? description,
    required String level,
    int? durationMinutes,
    required List<SessionExercise> exercises,
  }) async {
    final coachId = _coachId;
    final payload = {
      'coach_id': coachId,
      'title': title,
      'description': (description == null || description.isEmpty) ? null : description,
      'level': level,
      'duration_minutes': durationMinutes,
      'is_template': true,
    };

    final String sessionId;
    if (id == null) {
      final row = await _db.from('workouts').insert(payload).select('id').single();
      sessionId = row['id'] as String;
    } else {
      sessionId = id;
      await requireWritten(
        _db.from('workouts').update(payload).eq('id', id).select('id'),
        'the session',
      );
      await _db.from('workout_exercises').delete().eq('workout_id', id);
    }

    if (exercises.isNotEmpty) {
      await _db.from('workout_exercises').insert([
        for (var i = 0; i < exercises.length; i++)
          {
            'workout_id': sessionId,
            'name': exercises[i].name,
            'sets': exercises[i].sets,
            'reps': exercises[i].reps,
            'rest_seconds': exercises[i].restSeconds,
            'target_muscle': exercises[i].targetMuscle,
            'notes': exercises[i].notes,
            'position_index': i,
          },
      ]);
    }
    return sessionId;
  }

  @override
  Future<void> deleteSession(String id) async {
    await requireWritten(
      _db.from('workouts').delete().eq('id', id).select('id'),
      'the session',
    );
  }
}
