import '../../domain/entities/meal_entry.dart';
import '../../../targets/domain/entities/nutrition_target.dart';

/// What a food-log source has to answer, whoever is behind it.
///
/// The day's entries, the photo that belongs to an entry, the check-in that
/// saves a photo and a note as one row, and the target the client is on.
abstract interface class MealDataSource {
  Future<List<MealEntry>> entriesForDay(DateTime day, {String? clientId});

  Future<MealEntry> logEntry(MealEntry entry);

  Future<void> deleteEntry(String id);

  Future<String> attachPhoto({
    required DateTime day,
    required MealSlot slot,
    required List<int> bytes,
    required String extension,
    String? caption,
  });

  Future<String> saveCheckIn({
    required MealSlot slot,
    required int calories,
    String? defaultName,
    String? note,
    List<int>? photoBytes,
    String? libraryMealId,
    DateTime? day,
  });

  Future<NutritionTarget?> currentTarget({String? clientId});
}
