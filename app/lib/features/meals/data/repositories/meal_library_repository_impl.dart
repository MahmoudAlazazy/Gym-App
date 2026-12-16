import '../../domain/entities/catalogue_food.dart';
import '../../domain/entities/coach_meal.dart';
import '../../domain/repositories/meal_library_repository.dart';
import '../datasources/meal_library_remote_data_source.dart';

class MealLibraryRepositoryImpl implements MealLibraryRepository {
  const MealLibraryRepositoryImpl(this._remote);

  final MealLibraryRemoteDataSource _remote;

  @override
  Future<List<CatalogueFood>> searchCatalogue(String query, {int limit = 40}) =>
      _remote.searchCatalogue(query, limit: limit);

  @override
  Future<List<CoachMeal>> library(String coachId) => _remote.library(coachId);

  @override
  Future<CoachMeal> addFromCatalogue(String coachId, CatalogueFood food) =>
      _remote.create(CoachMeal(
        id: '',
        coachId: coachId,
        nameEn: food.nameEn,
        nameAr: food.nameAr,
        kcal: food.kcal,
        proteinG: food.proteinG,
        carbsG: food.carbsG,
        fatG: food.fatG,
        sourceFdcId: food.fdcId,
      ));

  @override
  Future<CoachMeal> create(CoachMeal meal) => _remote.create(meal);

  @override
  Future<CoachMeal> update(CoachMeal meal) => _remote.update(meal);

  @override
  Future<void> delete(String id) => _remote.delete(id);

  @override
  Future<BarcodeProduct?> lookupBarcode(String barcode) =>
      _remote.lookupBarcode(barcode);
}
