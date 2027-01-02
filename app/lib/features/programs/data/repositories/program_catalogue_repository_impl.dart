import '../../domain/entities/program_summary.dart';
import '../../domain/repositories/program_catalogue_repository.dart';
import '../datasources/program_catalogue_data_source.dart';

class ProgramCatalogueRepositoryImpl implements ProgramCatalogueRepository {
  const ProgramCatalogueRepositoryImpl(this._remote);

  final ProgramCatalogueDataSource _remote;

  @override
  Future<ProgramPage> browse({
    String query = '',
    String? level,
    String? equipment,
    String? goal,
    int page = 1,
    int limit = 50,
  }) {
    return _remote.browse(
      query: query,
      level: level,
      equipment: equipment,
      goal: goal,
      page: page,
      limit: limit,
    );
  }
}
