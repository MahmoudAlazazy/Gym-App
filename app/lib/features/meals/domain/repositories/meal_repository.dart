import '../entities/meal_entry.dart';
import '../entities/nutrition_target.dart';

abstract interface class MealRepository {
  Future<List<MealEntry>> entriesForDay(DateTime day);

  /// Writes one entry with its own numbers. Free text is allowed: [foodId] is
  /// null and the numbers come from what the client typed.
  Future<MealEntry> logEntry(MealEntry entry);

  Future<void> deleteEntry(String id);

  /// Uploads a photo for a meal and returns the row id.
  Future<String> attachPhoto({
    required DateTime day,
    required MealSlot slot,
    required List<int> bytes,
    required String extension,
    String? caption,
  });

  /// The coach's approved target, or null when he has not set one.
  Future<NutritionTarget?> currentTarget();
}
