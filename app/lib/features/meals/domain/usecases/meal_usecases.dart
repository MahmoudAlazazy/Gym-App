import '../entities/meal_entry.dart';
import '../../../targets/domain/entities/nutrition_target.dart';
import '../repositories/meal_repository.dart';

/// Loads one day of the client's log and his approved target.
class LoadMealDay {
  const LoadMealDay(this._repository);
  final MealRepository _repository;

  Future<({List<MealEntry> entries, NutritionTarget? target})> call(
      DateTime day) async {
    final entries = await _repository.entriesForDay(day);
    final target = await _repository.currentTarget();
    return (entries: entries, target: target);
  }
}

/// Logs one thing eaten. Refuses an entry with no numbers at all, so a free-text
/// meal can never be written as a silent zero.
class LogMealEntry {
  const LogMealEntry(this._repository);
  final MealRepository _repository;

  Future<MealEntry> call(MealEntry entry) {
    if (entry.name.trim().isEmpty) {
      throw ArgumentError('a meal entry needs a name');
    }
    if (entry.amount <= 0) {
      throw ArgumentError('a meal entry needs an amount');
    }
    if (entry.energyKcal < 0) {
      throw ArgumentError('a meal entry cannot have negative energy');
    }
    return _repository.logEntry(entry);
  }
}

/// Saves the check-in. Everything the screen collected arrives here: the photo
/// used to be dropped between the screen and the save.
class SaveMealCheckIn {
  const SaveMealCheckIn(this._repository);

  final MealRepository _repository;

  Future<String> call({
    required MealSlot slot,
    required int calories,

    /// What to call the entry when he wrote no note: the app's own words, in
    /// the app's language, never an English literal.
    String? defaultName,
    String? note,
    List<int>? photoBytes,
    String? libraryMealId,
    DateTime? day,
  }) =>
      _repository.saveCheckIn(
        slot: slot,
        calories: calories,
        note: note,
        photoBytes: photoBytes,
        libraryMealId: libraryMealId,
        day: day,
      );
}
