import '../entities/catalogue_food.dart';
import '../entities/coach_meal.dart';

/// The three layers of the meal library: the global catalogue, a coach's own
/// library, and the barcode lookup that fills one library row.
abstract interface class MealLibraryRepository {
  /// Searches the catalogue by either language. An empty query returns the
  /// most useful starting list rather than everything.
  Future<List<CatalogueFood>> searchCatalogue(String query, {int limit});

  /// One coach's library, newest first.
  Future<List<CoachMeal>> library(String coachId);

  /// Copies a catalogue food into the coach's library with its numbers.
  Future<CoachMeal> addFromCatalogue(String coachId, CatalogueFood food);

  /// Creates a meal with the coach's own numbers, photo or barcode.
  Future<CoachMeal> create(CoachMeal meal);

  Future<CoachMeal> update(CoachMeal meal);

  Future<void> delete(String id);

  /// Looks a product up by barcode through Open Food Facts, live, and returns
  /// what it found without saving anything. Null when the product is unknown.
  Future<BarcodeProduct?> lookupBarcode(String barcode);
}

/// What a barcode lookup returns: the product's name and its numbers.
class BarcodeProduct {
  const BarcodeProduct({
    required this.barcode,
    required this.name,
    this.brand,
    this.kcal,
    this.proteinG,
    this.carbsG,
    this.fatG,
  });

  final String barcode;
  final String name;
  final String? brand;

  /// Per 100 g, when the product carries it.
  final double? kcal;
  final double? proteinG;
  final double? carbsG;
  final double? fatG;
}
