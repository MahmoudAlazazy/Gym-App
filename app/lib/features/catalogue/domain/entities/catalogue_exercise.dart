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
    this.nameAr,
    this.bodyPartAr,
    this.equipmentAr,
    this.targetMuscleAr,
    this.targetMuscle,
    this.secondaryMuscles = const [],
    this.secondaryMusclesAr = const [],
    this.instructions = const [],
    this.instructionsAr = const [],
    this.description,
    this.descriptionAr,
    this.category,
    this.mediaUrl,
    this.mediaClipUrl,
    this.muscleMap,
    this.isVariant = false,
  });

  final String id;

  /// The catalogue's English name ("barbell bench press"). Search runs on this
  /// and on [nameAr]; the UI shows whichever language the reader is in.
  final String name;

  /// The same name in Arabic, from the catalogue's own translation.
  final String? nameAr;

  /// The Arabic words for the body part, the equipment and the target muscle,
  /// from the catalogue's own taxonomy.
  final String? bodyPartAr;
  final String? equipmentAr;
  final String? targetMuscleAr;

  final String bodyPart;
  final String equipment;
  final String? targetMuscle;
  final List<String> secondaryMuscles;

  /// The secondary muscles in Arabic, when the catalogue translates them.
  final List<String> secondaryMusclesAr;

  final List<String> instructions;
  final List<String> instructionsAr;
  final String? description;
  final String? descriptionAr;
  final String? category;

  /// The still, as a full URL served by our API.
  final String? mediaUrl;

  /// The three-second clip of the movement, as a full URL served by our API.
  final String? mediaClipUrl;

  /// Per-muscle weights from the catalogue ("chest": 1, "triceps": 0.4), when
  /// the exercise carries them.
  final Map<String, double>? muscleMap;

  /// True for the alternate demo of the same movement, which the catalogue
  /// keeps as its own entry with its own media.
  final bool isVariant;

  /// The name to show a reader of [arabic].
  String displayName({required bool arabic}) {
    final ar = nameAr?.trim();
    if (arabic && ar != null && ar.isNotEmpty) return ar;
    return name;
  }

  /// The instructions to show a reader of [arabic].
  List<String> instructionsFor({required bool arabic}) {
    if (arabic && instructionsAr.isNotEmpty) return instructionsAr;
    return instructions;
  }

  /// The body part to show a reader of [arabic].
  String bodyPartFor({required bool arabic}) =>
      (arabic ? bodyPartAr?.trim() : null)?.isNotEmpty == true ? bodyPartAr! : bodyPart;

  /// The equipment to show a reader of [arabic].
  String equipmentFor({required bool arabic}) =>
      (arabic ? equipmentAr?.trim() : null)?.isNotEmpty == true ? equipmentAr! : equipment;

  /// The target muscle to show a reader of [arabic].
  String? targetMuscleFor({required bool arabic}) {
    final ar = targetMuscleAr?.trim();
    if (arabic && ar != null && ar.isNotEmpty) return ar;
    return targetMuscle;
  }

  /// The secondary muscles to show a reader of [arabic].
  List<String> secondaryMusclesFor({required bool arabic}) {
    if (arabic && secondaryMusclesAr.length == secondaryMuscles.length) return secondaryMusclesAr;
    return secondaryMuscles;
  }

  /// Every muscle word this exercise names, target first.
  List<String> get muscleWords =>
      [if (targetMuscle != null) targetMuscle!, ...secondaryMuscles];
}
