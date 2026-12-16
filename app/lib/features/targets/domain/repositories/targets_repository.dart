import '../entities/nutrition_target.dart';
import '../entities/target_suggestion.dart';

/// The client's nutrition targets: what the app suggests, what the coach approved.
abstract interface class TargetsRepository {
  /// The approved target the client is on now, or null when there is none.
  Future<NutritionTarget?> current(String clientId);

  /// Stores a suggestion. It is not a target until a coach approves it.
  Future<NutritionTarget> suggest(String clientId, TargetSuggestion suggestion);

  /// The client accepts the numbers on his screen, suggested or adjusted. The
  /// row comes back approved for him and marked as his own acceptance, so the
  /// coach can still see it was not his decision.
  Future<NutritionTarget> accept({
    required int energyKcal,
    required int proteinG,
    required int carbG,
    required int fatG,
  });
}
