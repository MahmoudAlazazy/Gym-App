/// One row of the exercise catalogue the API serves.
///
/// The catalogue owns the exercise's name, the muscle it works and its picture;
/// a workout row only points at it. The Arabic name and labels are the
/// catalogue's own columns, so an Arabic screen shows the server's Arabic, not
/// a translation made up on the phone.
class CatalogueExercise {
  const CatalogueExercise({
    required this.id,
    required this.name,
    this.nameAr,
    this.bodyPart,
    this.bodyPartAr,
    this.equipment,
    this.equipmentAr,
    this.targetMuscle,
    this.mediaPath,
  });

  final String id;
  final String name;
  final String? nameAr;
  final String? bodyPart;
  final String? bodyPartAr;
  final String? equipment;
  final String? equipmentAr;
  final String? targetMuscle;

  /// The catalogue's picture, as a path on the API (`/api/v1/uploads/...`).
  /// Null when the catalogue holds no image for this exercise.
  final String? mediaPath;

  static String? _text(Object? value) {
    final text = value?.toString().trim();
    return (text == null || text.isEmpty) ? null : text;
  }

  factory CatalogueExercise.fromJson(Map<String, dynamic> json) {
    return CatalogueExercise(
      id: _text(json['id']) ?? '',
      name: _text(json['name']) ?? '',
      nameAr: _text(json['name_ar']),
      bodyPart: _text(json['body_part']),
      bodyPartAr: _text(json['body_part_ar']),
      equipment: _text(json['equipment']),
      equipmentAr: _text(json['equipment_ar']),
      targetMuscle: _text(json['target_muscle']),
      mediaPath: _text(json['media_path']),
    );
  }

  String nameIn(bool arabic) => arabic ? (nameAr ?? name) : name;

  String? bodyPartIn(bool arabic) =>
      arabic ? (bodyPartAr ?? bodyPart) : bodyPart;

  String? equipmentIn(bool arabic) =>
      arabic ? (equipmentAr ?? equipment) : equipment;
}
