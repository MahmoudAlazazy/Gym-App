import '../../../core/network/api_client.dart';
import '../domain/training_program.dart';
import 'programs_repository.dart';
import '../../../core/utils/json_value.dart';

/// The coach's programmes through the API.
///
/// A programme comes back with its day grid in the same response, each day
/// carrying the session it points at, so the list and the editor read one
/// request. Saving a grid replaces it on the server: a day turned back into a
/// rest day has no row afterwards, which is how a rest day is stored.
class ApiProgramsRepository implements ProgramsRepository {
  ApiProgramsRepository(this._api);

  final ApiClient _api;

  int _int(Object? v, [int fallback = 0]) => v is num ? v.toInt() : (v is String ? int.tryParse(v) ?? fallback : fallback);

  List<Map<String, dynamic>> _items(Object? data) => data is Map<String, dynamic>
      ? (data['items'] as List<dynamic>? ?? const <dynamic>[]).whereType<Map<String, dynamic>>().toList()
      : const <Map<String, dynamic>>[];

  @override
  Future<List<TrainingProgram>> loadPrograms() async {
    final data = await _api.get('/api/v1/coach/programs');
    return [
      for (final row in _items(data))
        TrainingProgram(
          id: row['id'] as String,
          title: row['title'] as String? ?? '',
          weeks: _int(row['weeks'], 4),
          goal: row['goal'] as String?,
          notes: row['notes'] as String?,
          createdAt: JsonValue.date(row['created_at']),
          days: [
            for (final day in (row['days'] as List<dynamic>? ?? const <dynamic>[]).whereType<Map<String, dynamic>>())
              ProgramDay(
                weekIndex: _int(day['week_index'], 1),
                dayOfWeek: _int(day['day_of_week'], 1),
                label: day['label'] as String?,
                workoutId: day['workout_id'] as String?,
                workoutTitle: day['workout_title'] as String?,
              ),
          ],
          assignedClients: _int(row['assigned_clients']),
          isActive: row['is_active'] != false,
        ),
    ];
  }

  @override
  Future<TrainingProgram> loadProgram(String id) async {
    final all = await loadPrograms();
    return all.firstWhere(
      (p) => p.id == id,
      orElse: () => throw StateError('program not found'),
    );
  }

  @override
  Future<String> createProgram({
    required String title,
    required int weeks,
    String? goal,
    String? notes,
  }) async {
    final data = await _api.post('/api/v1/coach/programs', body: {
      'title': title,
      'weeks': weeks,
      if (goal != null && goal.isNotEmpty) 'goal': goal,
      if (notes != null && notes.isNotEmpty) 'notes': notes,
    });
    final program = data is Map<String, dynamic> ? data['program'] : null;
    final id = program is Map<String, dynamic> ? program['id'] as String? : null;
    if (id == null) throw StateError('the server created the programme but returned no id');
    return id;
  }

  @override
  Future<void> updateProgram({
    required String id,
    required String title,
    required int weeks,
    String? goal,
    String? notes,
  }) async {
    await _api.patch('/api/v1/coach/programs/$id', body: {
      'title': title,
      'weeks': weeks,
      'goal': (goal == null || goal.isEmpty) ? null : goal,
      'notes': (notes == null || notes.isEmpty) ? null : notes,
    });
  }

  @override
  Future<void> saveDays(String programId, List<ProgramDay> days) async {
    await _api.put('/api/v1/coach/programs/$programId/days', body: {
      'days': [
        for (final day in days)
          if (!day.isRest)
            {
              'week_index': day.weekIndex,
              'day_of_week': day.dayOfWeek,
              'workout_id': day.workoutId,
              'label': day.label,
            },
      ],
    });
  }

  @override
  Future<void> deleteProgram(String id) async {
    await _api.delete('/api/v1/coach/programs/$id');
  }
}
