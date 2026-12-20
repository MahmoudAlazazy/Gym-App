import 'nutrition_plan.dart';

/// The client's nutrition plan and the changes he makes to it. The screens
/// depend on this contract; the HTTP implementation lives in the data layer.
abstract class NutritionSource {
  Future<NutritionPlan?> plan();

  Future<NutritionPlan?> swapItem(String itemId, String foodId, double grams);

  Future<NutritionPlan?> swapMeal(String mealId, String foodId, double grams);

  Future<void> setEaten(String mealId, {required bool eaten});
}
