import '../../../credits/domain/entities/exercise_attribution.dart';
import '../repositories/catalogue_repository.dart';

/// The licences and notices the catalogue is published under, for the credits
/// screen. Null-free: a source with no notice comes back with none, and the
/// screen says so instead of hiding the source.
class LoadAttributions {
  const LoadAttributions(this._repository);

  final CatalogueRepository _repository;

  Future<List<ExerciseAttribution>> call() => _repository.attributions();
}
