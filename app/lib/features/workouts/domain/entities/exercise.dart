/// A row of `public.exercise_catalogue`. Reference data: read-only in the app.
class Exercise {
  const Exercise({
    required this.id,
    required this.name,
    required this.bodyPart,
    required this.equipment,
    required this.targetMuscle,
    this.secondaryMuscles = const [],
    this.category = 'strength',
    this.instructions = const [],
    this.mediaPath,
    this.sourceLicense = 'MIT',
  });

  final String id;
  final String name;
  final String bodyPart;
  final String equipment;
  final String targetMuscle;
  final List<String> secondaryMuscles;
  final String category;
  final List<String> instructions;

  /// Coach-uploaded still or clip in Storage. Null means the app shows its
  /// placeholder; no third-party exercise media ships with the app.
  final String? mediaPath;
  final String sourceLicense;
}
