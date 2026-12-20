import 'dart:typed_data';



import '../domain/coach_meal.dart';

/// The coach's own meal library, the shared food catalogue behind it, and the
/// bucket his meal photos live in.
abstract class MealsRepository {
  Future<List<CoachMeal>> loadMeals({String query = ''});

  Future<List<CatalogueFood>> searchCatalogue(String query);

  /// Creates or updates a meal and returns its id.
  Future<String> saveMeal(CoachMealDraft draft);

  Future<void> deleteMeal(String id);

  Future<String> uploadPhoto({required Uint8List bytes, required String extension});

  Future<String?> photoUrl(String path);
}
