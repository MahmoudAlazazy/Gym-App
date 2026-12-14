import '../entities/nutrition_target.dart';
import '../entities/target_suggestion.dart';

/// The client's nutrition targets: what the app suggests, what the coach approved.
abstract interface class TargetsRepository {
  /// The approved target the client is on now, or null when there is none.
  Future<NutritionTarget?> current(String clientId);

  /// Stores a suggestion. It is not a target until a coach approves it.
  Future<NutritionTarget> suggest(String clientId, TargetSuggestion suggestion);

  /// The coach's decision, with his own numbers if he changed any.
  Future<NutritionTarget> approve({
    required String id,
    required int energyKcal,
    required int proteinG,
    required int carbG,
    required int fatG,
  });
}
