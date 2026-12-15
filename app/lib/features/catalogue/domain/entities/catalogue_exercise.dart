/// One row of the shared exercise catalogue, as the app needs it.
///
/// The catalogue is reference data: every signed-in user reads it, nobody
/// writes it from the app. Coach-authored exercises live in their own table.
class CatalogueExercise {
  const CatalogueExercise({
    required this.id,
    required this.name,
    required this.bodyPart,
    required this.equipment,
    this.targetMuscle,
    this.secondaryMuscles = const [],
    this.instructions = const [],
    this.category,
    this.mediaUrl,
  });

  final String id;

  /// The raw catalogue name, lowercase ("barbell bench press"). Search runs on
  /// this; the UI title-cases it at the edge.
  final String name;
  final String bodyPart;
  final String equipment;
  final String? targetMuscle;
  final List<String> secondaryMuscles;
  final List<String> instructions;
  final String? category;

  /// Where the exercise's picture lives, when the catalogue has one. Null
  /// today: the imported datasets carry no images, and the admin's own GIF
  /// folder is what fills this. The screen shows nothing rather than a
  /// broken box.
  final String? mediaUrl;

  /// Every muscle word this exercise names, target first.
  List<String> get muscleWords =>
      [if (targetMuscle != null) targetMuscle!, ...secondaryMuscles];
}
