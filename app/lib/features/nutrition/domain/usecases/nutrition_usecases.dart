import '../../../../core/result/result.dart';
import '../nutrition_plan.dart';
import '../repositories/nutrition_repository.dart';

/// The plan the coach sent, read once per visit.
class LoadNutritionPlan {
  const LoadNutritionPlan(this._repository);

  final NutritionRepository _repository;

  Future<Result<NutritionPlan?>> call() =>
      Result.guard(() => _repository.plan());
}

/// One item replaced with a catalogue food at his own weight.
class SwapNutritionItem {
  const SwapNutritionItem(this._repository);

  final NutritionRepository _repository;

  Future<Result<NutritionPlan?>> call(
          {required String itemId,
          required String foodId,
          required double grams}) =>
      Result.guard(() => _repository.swapItem(itemId, foodId, grams));
}

/// A whole meal replaced with one catalogue food.
class SwapNutritionMeal {
  const SwapNutritionMeal(this._repository);

  final NutritionRepository _repository;

  Future<Result<NutritionPlan?>> call(
          {required String mealId,
          required String foodId,
          required double grams}) =>
      Result.guard(() => _repository.swapMeal(mealId, foodId, grams));
}

/// The client's own tick on a meal.
class SetMealEaten {
  const SetMealEaten(this._repository);

  final NutritionRepository _repository;

  Future<Result<void>> call({required String mealId, required bool eaten}) =>
      Result.guard(() => _repository.setEaten(mealId, eaten: eaten));
}
