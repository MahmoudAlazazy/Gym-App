import '../entities/meal_entry.dart';
import '../../../targets/domain/entities/nutrition_target.dart';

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

  /// Saves the meal check-in as one row: photo, slot, note, calories and the
  /// library meal it came from.
  Future<String> saveCheckIn({
    required MealSlot slot,
    required int calories,

    /// What to call the entry when he wrote no note: the app's own words, in
    /// the app's language, never an English literal.
    String? defaultName,
    String? note,
    List<int>? photoBytes,
    String? libraryMealId,
    DateTime? day,
  });

  /// The coach's approved target, or null when he has not set one.
  Future<NutritionTarget?> currentTarget();
}
