import '../entities/catalogue_filters.dart';
import '../repositories/catalogue_repository.dart';

/// The values the catalogue's filters can offer.
///
/// The filters used to be built from whatever rows a screen happened to be
/// handed, which is empty on the live route: the sheets opened with nothing but
/// "all" in them. This asks the catalogue itself, so a filter lists real
/// values whether or not a list was passed in.
class LoadCatalogueFilters {
  const LoadCatalogueFilters(this._repository);

  final CatalogueRepository _repository;

  Future<CatalogueFilters> call() => _repository.filters();
}
