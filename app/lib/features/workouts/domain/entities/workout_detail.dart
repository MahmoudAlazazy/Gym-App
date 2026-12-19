/// One assigned workout and its exercises, as the app uses them.
///
/// They live in the domain, not beside the reader that builds them: the screen
/// and its cubit read these, and neither of them knows the API exists.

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
