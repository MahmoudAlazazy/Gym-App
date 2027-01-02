import '../entities/catalogue_exercise.dart';
import '../repositories/catalogue_repository.dart';

/// Browse the shared catalogue: search text plus optional body-part and
/// equipment filters.
class BrowseCatalogue {
  const BrowseCatalogue(this._repository);

  final CatalogueRepository _repository;

  Future<List<CatalogueExercise>> call({
    String query = '',
    String? bodyPart,
    String? equipment,
    int limit = 50,
    int page = 1,
  }) {
    return _repository.browse(
      query: query,
      bodyPart: bodyPart,
      equipment: equipment,
      limit: limit,
      page: page,
    );
  }
}
