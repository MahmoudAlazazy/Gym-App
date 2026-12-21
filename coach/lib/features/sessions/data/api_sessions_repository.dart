import '../../../core/network/api_client.dart';
import '../domain/booked_session.dart';
import '../domain/coach_session.dart';
import 'sessions_repository.dart';

/// The coach's sessions (workout templates and their exercises) through the API.
///
/// The list carries each session's exercises and how many times it is on a
/// client's calendar this week, so the session cards cost one request. Saving
/// sends the whole exercise list; the server replaces what is there, so an
/// exercise the coach removed does not survive the save.
class ApiSessionsRepository implements SessionsRepository {
  ApiSessionsRepository(this._api);

  final ApiClient _api;

  double? _weight(Object? v) => v == null ? null : double.tryParse('$v');


  int _int(Object? v, [int fallback = 0]) => v is num ? v.toInt() : (v is String ? int.tryParse(v) ?? fallback : fallback);

  List<Map<String, dynamic>> _items(Object? data) => data is Map<String, dynamic>
      ? (data['items'] as List<dynamic>? ?? const <dynamic>[]).whereType<Map<String, dynamic>>().toList()
      : const <Map<String, dynamic>>[];

  @override
  Future<List<CoachSession>> loadSessions() async {
    final data = await _api.get('/api/v1/coach/workouts');
    return [
      for (final row in _items(data))
        CoachSession(
          id: row['id'] as String,
          title: row['title'] as String? ?? '',
          description: row['description'] as String?,
          level: row['level'] as String? ?? 'intermediate',
          durationMinutes: row['duration_minutes'] == null ? null : _int(row['duration_minutes']),
          exercises: [
            for (final e in (row['exercises'] as List<dynamic>? ?? const <dynamic>[]).whereType<Map<String, dynamic>>())
              SessionExercise(
                id: e['id'] as String?,
                catalogueId: e['catalogue_id'] as String?,
                name: e['name'] as String? ?? '',
                sets: _int(e['sets'], 3),
                reps: e['reps'] as String? ?? '10',
                restSeconds: _int(e['rest_seconds'], 60),
                targetWeightKg: _weight(e['target_weight_kg']),
                targetMuscle: e['target_muscle'] as String?,
                notes: e['notes'] as String?,
                mediaPath: e['media_path'] as String?,
              ),
          ],
          assignedThisWeek: _int(row['assigned_this_week']),
        ),
    ];
  }

  @override
  Future<CoachSession> loadSession(String id) async {
    final all = await loadSessions();
    return all.firstWhere((s) => s.id == id);
  }

  List<Map<String, Object?>> _exercises(List<SessionExercise> exercises) => [
        for (final e in exercises)
          {
            // Both sent back so the API updates this row instead of rebuilding
            // the list: a rebuild drops the weight and the catalogue link.
            if (e.id != null) 'id': e.id,
            if (e.catalogueId != null) 'catalogue_id': e.catalogueId,
            'name': e.name,
            'sets': e.sets,
            'reps': e.reps,
            'rest_seconds': e.restSeconds,
            // Always sent, null included: clearing a prescribed weight is a
            // change the coach meant, not a field he left alone.
            'target_weight_kg': e.targetWeightKg,
            if (e.targetMuscle != null && e.targetMuscle!.isNotEmpty) 'target_muscle': e.targetMuscle,
            if (e.notes != null && e.notes!.isNotEmpty) 'notes': e.notes,
          },
      ];

  @override
  Future<String> saveSession({
    String? id,
    required String title,
    String? description,
    required String level,
    int? durationMinutes,
    required List<SessionExercise> exercises,
  }) async {
    // A field with nothing in it is left out, not sent as null: the API reads a
    // missing field as "not given", and rejects a null where it expects a
    // string or a number. Sending the null made a new session impossible to
    // save unless both were filled in.
    final body = <String, Object?>{
      'title': title,
      if (description != null && description.isNotEmpty) 'description': description,
      'level': level,
      if (durationMinutes != null) 'duration_minutes': durationMinutes,
      'exercises': _exercises(exercises),
    };
    if (id == null) {
      final data = await _api.post('/api/v1/coach/workouts', body: body);
      final workout = data is Map<String, dynamic> ? data['workout'] : null;
      final saved = workout is Map<String, dynamic> ? workout['id'] as String? : null;
      if (saved == null) throw StateError('the server saved the session but returned no id');
      return saved;
    }
    final data = await _api.patch('/api/v1/coach/workouts/$id', body: body);
    final workout = data is Map<String, dynamic> ? data['workout'] : null;
    final saved = workout is Map<String, dynamic> ? workout['id'] as String? : id;
    if (saved == null) throw StateError('the server saved the session but returned no id');
    return saved;
  }

  @override
  Future<void> deleteSession(String id) async {
    await _api.delete('/api/v1/coach/workouts/$id');
  }

  @override
  Future<List<BookedSession>> bookedSessions() async {
    final data = await _api.get('/api/v1/coach/sessions', query: {'when': 'upcoming'});
    return [
      for (final row in _items(data)) BookedSession.fromJson(row),
    ];
  }

  @override
  Future<BookedSession> scheduleSession({
    required String clientId,
    required DateTime startsAt,
    required DateTime endsAt,
    String? title,
    String? workoutId,
    String? location,
    String? notes,
  }) async {
    // Times go up in UTC: the server keeps a timestamptz, and a local time with
    // no zone on it would be read as the server's own clock.
    final data = await _api.post('/api/v1/coach/sessions', body: <String, Object?>{
      'client_id': clientId,
      'starts_at': startsAt.toUtc().toIso8601String(),
      'ends_at': endsAt.toUtc().toIso8601String(),
      if (title != null && title.isNotEmpty) 'title': title,
      if (workoutId != null) 'workout_id': workoutId,
      if (location != null && location.isNotEmpty) 'location': location,
      if (notes != null && notes.isNotEmpty) 'notes': notes,
    });
    final row = data is Map<String, dynamic> ? data['session'] : null;
    if (row is! Map<String, dynamic>) {
      throw StateError('the server booked the session but returned no row');
    }
    return BookedSession.fromJson(row);
  }
}
