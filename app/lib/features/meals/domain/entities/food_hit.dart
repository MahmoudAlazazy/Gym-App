/// One food from the club's own catalogue, with the numbers it is sold with:
/// every value is per 100 g, which is how the catalogue stores them and how the
/// screen shows them before the client picks a weight.
class FoodHit {
  const FoodHit({
    required this.id,
    required this.name,
    this.nameAr,
    this.barcode,
    required this.kcalPer100,
    required this.proteinPer100,
    required this.carbsPer100,
    required this.fatPer100,
    this.fibrePer100,
    this.portionLabel,
    this.portionGrams,
  });

  final String id;
  final String name;
  final String? nameAr;
  final String? barcode;
  final double kcalPer100;
  final double proteinPer100;
  final double carbsPer100;
  final double fatPer100;
  final double? fibrePer100;

  /// How an Egyptian household measures this food: a رغيف, a كوباية, a طبق, a
  /// معلقة, and how many grams that is. The catalogue's own definition, not a
  /// guess by the screen.
  final String? portionLabel;
  final double? portionGrams;

  /// The numbers for one portion, for the row that shows them.
  double get portionKcal => portionGrams == null ? kcalPer100 : kcalPer100 * portionGrams! / 100;

  /// The name to draw: his language when the catalogue has it.
  String label({required bool arabic}) {
    final ar = nameAr?.trim() ?? '';
    if (arabic && ar.isNotEmpty) return ar;
    return name.trim();
  }
}
