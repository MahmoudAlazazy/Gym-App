import 'dart:typed_data';

import '../domain/coach_meal.dart';

/// The coach's own meal library, the shared food catalogue behind it, and the
/// bucket his meal photos live in.
/// One page of the meal library, and whether another page follows.
class MealsPage {
  const MealsPage({required this.items, this.hasMore = false, this.total});

  final List<CoachMeal> items;
  final bool hasMore;

  /// How many meals the library holds in all, when the server says.
  final int? total;
}

/// A library that can be read a page at a time. Separate from
/// [MealsRepository] so a demo or a test that hands back the whole list keeps
/// working.
abstract class PagedMealsRepository {
  Future<MealsPage> loadMealsPage({String query, int page, int limit});
}

abstract class MealsRepository {
  Future<List<CoachMeal>> loadMeals({String query = ''});

  Future<List<CatalogueFood>> searchCatalogue(String query);

  /// Creates or updates a meal and returns its id.
  Future<String> saveMeal(CoachMealDraft draft);

  Future<void> deleteMeal(String id);

  Future<String> uploadPhoto(
      {required Uint8List bytes, required String extension});

  Future<String?> photoUrl(String path);
}
