import '../entities/catalogue_exercise.dart';
import '../entities/catalogue_filters.dart';

/// Read-only access to the shared catalogue.
abstract interface class CatalogueRepository {
  /// Rows matching [query] (raw, lowercase, matched on name), narrowed by
  /// [bodyPart] and [equipment] when given.
  Future<List<CatalogueExercise>> browse({
    String query = '',
    String? bodyPart,
    String? equipment,
    String? target,
    int limit = 50,
    int page = 1,
  });

  /// One row by id, with its instructions.
  Future<CatalogueExercise?> byId(String id);

  /// The body parts, equipment and target muscles the catalogue can be
  /// filtered by.
  Future<CatalogueFilters> filters();

  /// How many rows match, without reading them: the filter sheets print it on
  /// their button before anything is applied.
  Future<int> count({
    String query = '',
    String? bodyPart,
    String? equipment,
    String? target,
  });
}
