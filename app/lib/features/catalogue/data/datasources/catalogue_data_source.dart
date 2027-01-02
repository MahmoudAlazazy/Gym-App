import '../../domain/entities/catalogue_exercise.dart';
import '../../domain/entities/catalogue_filters.dart';

/// What the catalogue repository needs, from whichever backend answers.
///
/// The catalogue is reference data: readable by anyone signed in, written by
/// nobody from the app. That is why it is the first read the app moves onto the
/// API: nothing here can leave a screen stale after a save.
abstract class CatalogueDataSource {
  Future<List<CatalogueExercise>> browse({
    String query,
    String? bodyPart,
    String? equipment,
    String? target,
    int limit,
    int page,
  });

  Future<CatalogueExercise?> byId(String id);

  Future<CatalogueFilters> filters();

  Future<int> count(
      {String query, String? bodyPart, String? equipment, String? target});
}
