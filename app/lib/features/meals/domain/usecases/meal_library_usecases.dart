import '../entities/catalogue_food.dart';
import '../entities/coach_meal.dart';
import '../repositories/meal_library_repository.dart';

class SearchCatalogue {
  const SearchCatalogue(this._repository);

  final MealLibraryRepository _repository;

  Future<List<CatalogueFood>> call(String query, {int limit = 40}) =>
      _repository.searchCatalogue(query, limit: limit);
}

class LoadCoachLibrary {
  const LoadCoachLibrary(this._repository);

  final MealLibraryRepository _repository;

  Future<List<CoachMeal>> call(String coachId) => _repository.library(coachId);
}

class AddCatalogueFoodToLibrary {
  const AddCatalogueFoodToLibrary(this._repository);

  final MealLibraryRepository _repository;

  Future<CoachMeal> call(String coachId, CatalogueFood food) =>
      _repository.addFromCatalogue(coachId, food);
}

class SaveCoachMeal {
  const SaveCoachMeal(this._repository);

  final MealLibraryRepository _repository;

  Future<CoachMeal> call(CoachMeal meal) =>
      meal.id.isEmpty ? _repository.create(meal) : _repository.update(meal);
}

class DeleteCoachMeal {
  const DeleteCoachMeal(this._repository);

  final MealLibraryRepository _repository;

  Future<void> call(String id) => _repository.delete(id);
}

class LookupBarcode {
  const LookupBarcode(this._repository);

  final MealLibraryRepository _repository;

  Future<BarcodeProduct?> call(String barcode) =>
      _repository.lookupBarcode(barcode);
}
