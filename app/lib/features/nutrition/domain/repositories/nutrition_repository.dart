import '../nutrition_plan.dart';

/// The plan the coach sent, and the client's own tick on each meal. The screen
/// asks for this; the reader that knows the API is behind it.
abstract interface class NutritionRepository {
  /// The newest plan the coach sent, or null when he has not sent one.
  Future<NutritionPlan?> plan();

  /// One item of his plan, replaced with a catalogue food at his own weight.
  /// The answer is the whole plan again, already recomputed by the server.
  Future<NutritionPlan?> swapItem(String itemId, String foodId, double grams);

  /// A whole meal replaced with one catalogue food at his own weight.
  Future<NutritionPlan?> swapMeal(String mealId, String foodId, double grams);

  /// Marks a meal eaten today, or takes the tick back.
  Future<void> setEaten(String mealId, {required bool eaten});
}
