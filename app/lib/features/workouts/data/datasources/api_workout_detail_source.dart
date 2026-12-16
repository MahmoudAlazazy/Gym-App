import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_config.dart';

/// One assigned workout with its exercises in the coach's order.
///
/// The detail page shows the session the coach built, so everything here comes
/// from the assignment the API returns: the title he gave it, the muscles its
/// exercises train, and each exercise's sets and reps. Nothing is derived.
class WorkoutDetail {
  const WorkoutDetail({
    required this.assignmentId,
    required this.title,
    this.coachName,
    this.focus = const [],
    this.exercises = const [],
  });

  final String assignmentId;
  final String title;

  /// The coach who assigned it, for the line under the title.
  final String? coachName;

  /// The muscles the session trains, from its exercises' own target muscle.
  final List<String> focus;

  final List<DetailExercise> exercises;
}

class DetailExercise {
  const DetailExercise({
    required this.id,
    required this.name,
    this.nameAr,
    required this.sets,
    required this.reps,
    this.targetMuscle,
    this.targetMuscleAr,
    this.restSeconds = 60,
    this.targetWeightKg,
    this.catalogueId,
    this.bodyPart,
    this.bodyPartAr,
    this.equipment,
    this.equipmentAr,
    this.secondaryMuscles = const [],
    this.secondaryMusclesAr = const [],
    this.instructions = const [],
    this.instructionsAr = const [],
    this.mediaUrl,
    this.mediaClipUrl,
    this.status = 'pending',
  });

  /// Row id in workout_exercises, which is what a logged set points at.
  final String id;
  final String name;
  final String? nameAr;
  final int sets;
  final String reps;
  final String? targetMuscle;
  final String? targetMuscleAr;

  /// The catalogue row behind this one, when the coach picked it from the
  /// catalogue rather than typing it in.
  final String? catalogueId;

  /// The catalogue's body part for the movement, which the plan draws as its
  /// muscle pills.
  final String? bodyPart;
  final String? bodyPartAr;
  final String? equipment;
  final String? equipmentAr;

  /// The muscles the movement also works, and how to do it: the exercise page
  /// draws both, so they travel with the row rather than costing a second call.
  final List<String> secondaryMuscles;
  final List<String> secondaryMusclesAr;
  final List<String> instructions;
  final List<String> instructionsAr;

  /// The catalogue's still and clip, as full URLs. Null when the coach typed
  /// the exercise himself.
  final String? mediaUrl;
  final String? mediaClipUrl;

  /// pending, done or skipped: what the client has already ticked.
  final String status;

  /// The rest the coach set between sets of this exercise.
  final int restSeconds;

  /// The load the coach prescribed, in kg. Null when he did not set one.
  final double? targetWeightKg;
}

/// Reads one assignment from the API: `GET /api/client/workouts/:id`.
class ApiWorkoutDetailSource {
  const ApiWorkoutDetailSource(this._api);

  final ApiClient _api;

  int _int(Object? v, [int fallback = 0]) => v is num
      ? v.toInt()
      : (v is String ? int.tryParse(v) ?? fallback : fallback);

  List<String> _strings(Object? raw) =>
      (raw as List?)
          ?.map((e) => '$e')
          .where((e) => e.isNotEmpty)
          .toList(growable: false) ??
      const [];

  /// A media path from the API is a path on our own host, so it becomes a full
  /// URL here, exactly as the catalogue source does it.
  String? _url(Object? raw) {
    final path = raw is String ? raw.trim() : '';
    if (path.isEmpty) return null;
    if (path.startsWith('http://') || path.startsWith('https://')) return path;
    final base = ApiConfig.normalizedBaseUrl;
    return path.startsWith('/') ? '$base$path' : '$base/$path';
  }

  Future<WorkoutDetail> load(String assignmentId) async {
    final data = await _api.get('/api/v1/client/workouts/$assignmentId');
    final map = data is Map
        ? data.map((k, v) => MapEntry('$k', v))
        : const <String, dynamic>{};
    final assignment = map['assignment'] is Map
        ? (map['assignment'] as Map).map((k, v) => MapEntry('$k', v))
        : const <String, dynamic>{};
    final rows = map['exercises'] is List
        ? (map['exercises'] as List)
        : const <dynamic>[];
    // The ticks the client left, keyed by the row they belong to.
    final statusRows = map['exercise_status'] is List
        ? (map['exercise_status'] as List)
        : const <dynamic>[];
    final statuses = <String, String>{
      for (final row in statusRows)
        if (row is Map && row['workout_exercise_id'] != null)
          '${row['workout_exercise_id']}': '${row['status'] ?? 'pending'}',
    };
    final exercises = <DetailExercise>[
      for (final row in rows)
        if (row is Map)
          DetailExercise(
            id: '${row['id'] ?? ''}',
            name: '${row['name'] ?? ''}',
            nameAr: row['name_ar'] as String?,
            sets: _int(row['sets']),
            reps: '${row['reps'] ?? ''}',
            targetMuscle: row['target_muscle'] as String?,
            targetMuscleAr: row['target_muscle_ar'] as String?,
            restSeconds: _int(row['rest_seconds'], 60),
            targetWeightKg: row['target_weight_kg'] == null
                ? null
                : double.tryParse('${row['target_weight_kg']}'),
            catalogueId: row['catalogue_id'] as String?,
            bodyPart: row['body_part'] as String?,
            bodyPartAr: row['body_part_ar'] as String?,
            equipment: row['equipment'] as String?,
            equipmentAr: row['equipment_ar'] as String?,
            secondaryMuscles: _strings(row['secondary_muscles']),
            secondaryMusclesAr: _strings(row['secondary_muscles_ar']),
            instructions: _strings(row['instructions']),
            instructionsAr: _strings(row['instructions_ar']),
            mediaUrl: _url(row['media_path']),
            mediaClipUrl: _url(row['media_clip_path']),
            status: statuses['${row['id'] ?? ''}'] ?? 'pending',
          ),
    ];
    final focus = <String>[];
    for (final e in exercises) {
      final muscle = e.targetMuscle?.trim();
      if (muscle != null && muscle.isNotEmpty && !focus.contains(muscle))
        focus.add(muscle);
    }
    return WorkoutDetail(
      assignmentId: assignmentId,
      title: (assignment['title'] as String?) ?? '',
      coachName: assignment['coach_name'] as String?,
      focus: focus,
      exercises: exercises,
    );
  }
}
