import '../../domain/entities/catalogue_exercise.dart';
import '../../domain/entities/catalogue_filters.dart';
import '../../domain/repositories/catalogue_repository.dart';
import '../datasources/catalogue_data_source.dart';

class CatalogueRepositoryImpl implements CatalogueRepository {
  const CatalogueRepositoryImpl(this._remote);

  final CatalogueDataSource _remote;

  @override
  Future<List<CatalogueExercise>> browse({
    String query = '',
    String? bodyPart,
    String? equipment,
    int limit = 50,
    int page = 1,
  }) {
    return _remote.browse(
      query: query,
      bodyPart: bodyPart,
      equipment: equipment,
      limit: limit,
      page: page,
    );
  }

  @override
  Future<CatalogueExercise?> byId(String id) => _remote.byId(id);

  @override
  Future<CatalogueFilters> filters() => _remote.filters();

  @override
  Future<int> count({String query = '', String? bodyPart, String? equipment}) =>
      _remote.count(query: query, bodyPart: bodyPart, equipment: equipment);
}
