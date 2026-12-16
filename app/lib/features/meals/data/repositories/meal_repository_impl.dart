import '../../domain/entities/meal_entry.dart';
import '../../domain/entities/nutrition_target.dart';
import '../../domain/repositories/meal_repository.dart';
import '../datasources/meal_remote_data_source.dart';

class MealRepositoryImpl implements MealRepository {
  const MealRepositoryImpl(this._remote);

  final MealRemoteDataSource _remote;

  @override
  Future<List<MealEntry>> entriesForDay(DateTime day) =>
      _remote.entriesForDay(day);

  @override
  Future<MealEntry> logEntry(MealEntry entry) => _remote.logEntry(entry);

  @override
  Future<void> deleteEntry(String id) => _remote.deleteEntry(id);

  @override
  Future<String> attachPhoto({
    required DateTime day,
    required MealSlot slot,
    required List<int> bytes,
    required String extension,
    String? caption,
  }) =>
      _remote.attachPhoto(
        day: day,
        slot: slot,
        bytes: bytes,
        extension: extension,
        caption: caption,
      );

  @override
  Future<String> saveCheckIn({
    required MealSlot slot,
    required int calories,
    String? note,
    List<int>? photoBytes,
    String? libraryMealId,
    DateTime? day,
  }) =>
      _remote.saveCheckIn(
        slot: slot,
        calories: calories,
        note: note,
        photoBytes: photoBytes,
        libraryMealId: libraryMealId,
        day: day,
      );

  @override
  Future<NutritionTarget?> currentTarget() => _remote.currentTarget();
}
