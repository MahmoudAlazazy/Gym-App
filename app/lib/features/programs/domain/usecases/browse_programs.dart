import '../entities/program_summary.dart';
import '../repositories/program_catalogue_repository.dart';

/// The programs list, and the total the filter sheet's button shows.
class BrowsePrograms {
  const BrowsePrograms(this._repository);

  final ProgramCatalogueRepository _repository;

  Future<ProgramPage> call({
    String query = '',
    String? level,
    String? equipment,
    String? goal,
    int page = 1,
    int limit = 50,
  }) {
    return _repository.browse(
      query: query,
      level: level,
      equipment: equipment,
      goal: goal,
      page: page,
      limit: limit,
    );
  }
}
