/// One food from the global catalogue, with its numbers per 100 g.
///
/// The catalogue is reference data seeded from USDA FoodData Central: public
/// domain, CC0 1.0. Only the description and the four numbers were taken.
class CatalogueFood {
  const CatalogueFood({
    required this.fdcId,
    required this.nameEn,
    required this.kcal,
    this.nameAr,
    this.proteinG,
    this.carbsG,
    this.fatG,
  });

  final int fdcId;
  final String nameEn;

  /// The curated Arabic name, when this food is one an Egyptian coach uses.
  /// Null for the rest, which stay searchable by their English name.
  final String? nameAr;
  final double kcal;
  final double? proteinG;
  final double? carbsG;
  final double? fatG;

  /// What the coach reads: the Arabic name when there is one, the English name
  /// underneath so both are visible and both can be searched.
  String get displayName => nameAr ?? nameEn;
}
