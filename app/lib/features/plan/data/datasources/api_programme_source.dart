import '../../../../core/network/api_client.dart';

/// The programme the coach sent, with the days of the current week and the
/// exercises the coach put in each of those days.
///
/// Everything here comes from the API: the programme's own title, the coach's
/// name, which week of it the client is in today, and each day's session with
/// its exercises in the order they are performed. Nothing is derived.
class Programme {
  const Programme({
    required this.title,
    required this.weeks,
    required this.weekIndex,
    this.coachName,
    this.days = const [],
  });

  final String title;
  final int weeks;
  final int weekIndex;
  final String? coachName;
  final List<ProgrammeDay> days;
}

class ProgrammeDay {
  const ProgrammeDay({
    required this.dayOfWeek,
    this.workoutTitle,
    this.label,
    this.durationMinutes,
    this.exercises = const [],
  });

  /// 1 is Monday, 7 is Sunday, as the programme grid stores it.
  final int dayOfWeek;
  final String? workoutTitle;

  /// A day the coach named but did not tie to a session, such as a rest day.
  final String? label;
  final int? durationMinutes;
  final List<ProgrammeExercise> exercises;
}

class ProgrammeExercise {
  const ProgrammeExercise({
    required this.name,
    required this.sets,
    required this.reps,
    this.restSeconds,
  });

  final String name;
  final int sets;
  final String reps;
  final int? restSeconds;
}

/// Reads the client's programme: `GET /api/client/program`.
class ApiProgrammeSource {
  const ApiProgrammeSource(this._api);

  final ApiClient _api;

  int? _int(Object? v) =>
      v is num ? v.toInt() : (v is String ? int.tryParse(v) : null);

  Future<Programme?> load() async {
    final data = await _api.get('/api/v1/client/program');
    final map = data is Map
        ? data.map((k, v) => MapEntry('$k', v))
        : const <String, dynamic>{};
    final program = map['program'] is Map
        ? (map['program'] as Map).map((k, v) => MapEntry('$k', v))
        : const <String, dynamic>{};
    if (program.isEmpty) return null;

    final days = <ProgrammeDay>[];
    final rows =
        map['days'] is List ? (map['days'] as List) : const <dynamic>[];
    for (final row in rows) {
      if (row is! Map) continue;
      final dayOfWeek = _int(row['day_of_week']);
      if (dayOfWeek == null) continue;
      final exercises = <ProgrammeExercise>[];
      final exerciseRows = row['exercises'] is List
          ? (row['exercises'] as List)
          : const <dynamic>[];
      for (final e in exerciseRows) {
        if (e is! Map) continue;
        exercises.add(
          ProgrammeExercise(
            name: '${e['name'] ?? ''}',
            sets: _int(e['sets']) ?? 0,
            reps: '${e['reps'] ?? ''}',
            restSeconds: _int(e['rest_seconds']),
          ),
        );
      }
      days.add(
        ProgrammeDay(
          dayOfWeek: dayOfWeek,
          workoutTitle: (row['workout_title'] as String?)?.trim(),
          label: (row['label'] as String?)?.trim(),
          durationMinutes: _int(row['duration_minutes']),
          exercises: exercises,
        ),
      );
    }

    return Programme(
      title: (program['title'] as String?) ?? '',
      weeks: _int(program['weeks']) ?? 4,
      weekIndex: _int(map['week_index']) ?? 1,
      coachName: (program['coach_name'] as String?)?.trim(),
      days: days,
    );
  }
}
