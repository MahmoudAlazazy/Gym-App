/// The values the catalogue can be filtered by.
///
/// The list comes from the catalogue itself (`/catalogue/meta`), which counts
/// the visible rows, so a filter can only ever offer a value that will return
/// something. Each entry is the code the catalogue stores and filters on
/// ('upper legs', 'barbell'), which the screens turn into words.
class CatalogueFilters {
  const CatalogueFilters({
    this.bodyParts = const [],
    this.equipment = const [],
    this.targetMuscles = const [],
  });

  final List<String> bodyParts;
  final List<String> equipment;
  final List<String> targetMuscles;

  bool get isEmpty =>
      bodyParts.isEmpty && equipment.isEmpty && targetMuscles.isEmpty;
}
