import '../../domain/entities/catalogue_exercise.dart';
import '../../../credits/domain/entities/exercise_attribution.dart';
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
  }) {
    return _remote.browse(
      query: query,
      bodyPart: bodyPart,
      equipment: equipment,
      limit: limit,
    );
  }

  @override
  Future<CatalogueExercise?> byId(String id) => _remote.byId(id);

  @override
  Future<List<ExerciseAttribution>> attributions() => _remote.attributions();
}
