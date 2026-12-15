import '../../../../core/network/api_client.dart';

/// One assigned workout with its exercises in the coach's order.
///
/// The detail page shows the session the coach built, so everything here comes
/// from the assignment the API returns: the title he gave it, the muscles its
/// exercises train, and each exercise's sets and reps. Nothing is derived.
class WorkoutDetail {
  const WorkoutDetail({
    required this.assignmentId,
    required this.title,
    this.focus = const [],
    this.exercises = const [],
  });

  final String assignmentId;
  final String title;

  /// The muscles the session trains, from its exercises' own target muscle.
  final List<String> focus;

  final List<DetailExercise> exercises;
}

class DetailExercise {
  const DetailExercise({
    required this.id,
    required this.name,
    required this.sets,
    required this.reps,
    this.targetMuscle,
    this.restSeconds = 60,
    this.targetWeightKg,
  });

  /// Row id in workout_exercises, which is what a logged set points at.
  final String id;
  final String name;
  final int sets;
  final String reps;
  final String? targetMuscle;

  /// The rest the coach set between sets of this exercise.
  final int restSeconds;

  /// The load the coach prescribed, in kg. Null when he did not set one.
  final double? targetWeightKg;
}

/// Reads one assignment from the API: `GET /api/client/workouts/:id`.
class ApiWorkoutDetailSource {
  const ApiWorkoutDetailSource(this._api);

  final ApiClient _api;

  int _int(Object? v, [int fallback = 0]) =>
      v is num ? v.toInt() : (v is String ? int.tryParse(v) ?? fallback : fallback);

  Future<WorkoutDetail> load(String assignmentId) async {
    final data = await _api.get('/api/v1/client/workouts/$assignmentId');
    final map = data is Map ? data.map((k, v) => MapEntry('$k', v)) : const <String, dynamic>{};
    final assignment = map['assignment'] is Map
        ? (map['assignment'] as Map).map((k, v) => MapEntry('$k', v))
        : const <String, dynamic>{};
    final rows = map['exercises'] is List ? (map['exercises'] as List) : const <dynamic>[];
    final exercises = <DetailExercise>[
      for (final row in rows)
        if (row is Map)
          DetailExercise(
            id: '${row['id'] ?? ''}',
            name: '${row['name'] ?? ''}',
            sets: _int(row['sets']),
            reps: '${row['reps'] ?? ''}',
            targetMuscle: row['target_muscle'] as String?,
            restSeconds: _int(row['rest_seconds'], 60),
            targetWeightKg: row['target_weight_kg'] == null
                ? null
                : double.tryParse('${row['target_weight_kg']}'),
          ),
    ];
    final focus = <String>[];
    for (final e in exercises) {
      final muscle = e.targetMuscle?.trim();
      if (muscle != null && muscle.isNotEmpty && !focus.contains(muscle)) focus.add(muscle);
    }
    return WorkoutDetail(
      assignmentId: assignmentId,
      title: (assignment['title'] as String?) ?? '',
      focus: focus,
      exercises: exercises,
    );
  }
}
